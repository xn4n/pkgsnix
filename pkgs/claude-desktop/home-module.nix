self:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.programs.claude-desktop;
  app = "${cfg.package}/Applications/Claude.app";
  link = "${config.home.homeDirectory}/Applications/Claude.app";
  # No Applications directory in this profile output: copyApps cannot copy
  # the bundle. The command and the managed Finder link use the same store app.
  cli = pkgs.runCommand "claude-desktop-launcher-${cfg.package.version}" { } ''
    mkdir -p "$out/bin"
    ln -s ${lib.escapeShellArg "${app}/Contents/MacOS/Claude"} "$out/bin/claude-desktop"
  '';
  register = pkgs.writeShellScript "claude-desktop-register" (builtins.readFile ./register-app.sh);
  preflight = pkgs.writeShellScript "claude-desktop-check-running" (
    builtins.readFile ./check-running.sh
  );
in
{
  options.programs.claude-desktop = {
    enable = lib.mkEnableOption "Claude Desktop with a store-only macOS app and launch registration on activation";
    runningAppPolicy = lib.mkOption {
      type = lib.types.enum [
        "require-closed"
        "warn"
        "ignore"
      ];
      default = "require-closed";
      description = ''
        When the Claude Desktop link would change while Claude is running:
        require-closed stops Home Manager activation before changing files
        (save and quit the app, then rerun the switch), warn continues with a
        message, and ignore skips the check. No setting terminates the app.
      '';
    };
    package = lib.mkOption {
      type = lib.types.package;
      default = self.packages.${pkgs.stdenv.hostPlatform.system}.claude-desktop;
      defaultText = lib.literalExpression "xn4n.packages.\${pkgs.stdenv.hostPlatform.system}.claude-desktop";
      description = "Claude Desktop package whose signed app remains in the Nix store.";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = pkgs.stdenv.hostPlatform.system == "aarch64-darwin";
        message = "programs.claude-desktop supports Apple Silicon macOS only.";
      }
      {
        assertion = !(builtins.any (p: toString p == toString cfg.package) config.home.packages);
        message = "Remove Claude Desktop from home.packages when programs.claude-desktop.enable is used.";
      }
    ];
    home.packages = [ cli ];
    home.file."Applications/Claude.app".source = app;

    home.activation.claudeDesktopPreflight = lib.hm.dag.entryBefore [ "writeBoundary" ] ''
      run ${preflight} ${lib.escapeShellArg app} ${lib.escapeShellArg link} ${lib.escapeShellArg cfg.runningAppPolicy}
    '';

    # Register in the login user's database, after the link and existing app
    # management hooks. Never terminate a running app or reset LaunchServices.
    home.activation.claudeDesktopRegister =
      lib.hm.dag.entryAfter
        [
          "linkGeneration"
          "copyApps"
          "lsPrune"
        ]
        ''
          run ${register} ${lib.escapeShellArg app} ${lib.escapeShellArg link} || warnEcho "Claude Desktop registration failed; retry on the next switch."
        '';
  };
}
