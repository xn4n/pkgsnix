{ lib, stdenv }:

let
  pin = lib.importJSON ./hashes.json;
  # Locked ref (rev + narHash), so getFlake works in pure evaluation and
  # builds with upstream's own flake.lock and nixpkgs.
  upstream = builtins.getFlake "github:NousResearch/hermes-agent/${pin.rev}?narHash=${pin.narHash}";
  uv2nix = upstream.inputs.uv2nix;
  # Extend only the Hermes wheel overlay. Keep upstream's lock, Python
  # interpreter, frontends and all other dependencies unchanged.
  policyUv2nix = uv2nix // {
    lib = uv2nix.lib // {
      workspace = uv2nix.lib.workspace // {
        loadWorkspace =
          args:
          let
            workspace = uv2nix.lib.workspace.loadWorkspace args;
          in
          workspace
          // {
            mkPyprojectOverlay =
              overlayArgs:
              lib.composeExtensions (workspace.mkPyprojectOverlay overlayArgs) (
                _final: prev: {
                  hermes-agent = prev.hermes-agent.overrideAttrs (old: {
                    patches = (old.patches or [ ]) ++ [ ./nix-runtime-policy.patch ];
                  });
                }
              );
          };
      };
    };
  };
  hermes = upstream.packages.${stdenv.hostPlatform.system}.minimal.override {
    # Upstream's Nix package defaults to "0.0.0".
    inherit (pin) version;
    uv2nix = policyUv2nix;
    # No "cron": croniter is core, and the empty extra is missing from
    # uv.lock, which uv2nix rejects.
    extraDependencyGroups = [
      "telegram"
      "mcp"
    ];
  };
in
hermes.overrideAttrs (old: {
  # Built and cached for x86_64-linux only.
  meta = old.meta // {
    platforms = [ "x86_64-linux" ];
  };
})
