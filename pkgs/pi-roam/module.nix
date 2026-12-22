self:
{
  config,
  options,
  lib,
  pkgs,
  ...
}:

# One module for both nix-darwin and NixOS: Pi Roam's device policy, which the
# server reads from a root-owned pi.json (/etc/pi on Linux, /Library/Application
# Support/Pi on macOS) and which a user's own config can't loosen. The platform
# is detected from the declared options rather than `pkgs`, which would recurse.
let
  inherit (lib)
    literalExpression
    mkEnableOption
    mkIf
    mkMerge
    mkOption
    optionalAttrs
    types
    ;
  cfg = config.programs.pi-roam;
  isDarwin = options ? launchd;
  format = pkgs.formats.json { };
  policy = lib.recursiveUpdate (optionalAttrs (cfg.allowPluginSources != null) {
    plugins.allowSources = cfg.allowPluginSources;
  }) cfg.policy;
  policyFile = format.generate "pi-roam-policy.json" policy;
  darwinPolicy = "/Library/Application Support/Pi/pi.json";
in
{
  options.programs.pi-roam = {
    enable = mkEnableOption "Pi Roam, with its device policy";
    package = mkOption {
      type = types.package;
      default = self.packages.${pkgs.stdenv.hostPlatform.system}.pi-roam;
      defaultText = literalExpression "xn4n.packages.\${pkgs.stdenv.hostPlatform.system}.pi-roam";
      description = "Pi Roam package to install.";
    };
    allowPluginSources = mkOption {
      type = types.nullOr (types.listOf (types.attrsOf types.str));
      default = [ ];
      example = [ { npm = "@example/*"; } ];
      description = ''
        Plugin sources `pi-roam plugin install` may add (device policy's
        `plugins.allowSources`: `npm`, `git` or `folder` patterns). Pi Roam
        fetches a source's code at run time, outside Nix, so `[ ]`, the
        default, admits none. `null` leaves upstream's behavior: any source.
      '';
    };
    policy = mkOption {
      inherit (format) type;
      default = { };
      example = {
        plugins.ownFolder = false;
      };
      description = ''
        Further device policy, written to Pi Roam's machine-wide `pi.json`
        (`plugins` and `kinds` sections). Upstream refuses to start on a key it
        doesn't know.
      '';
    };
  };

  config = mkMerge [
    (mkIf cfg.enable { environment.systemPackages = [ cfg.package ]; })

    (optionalAttrs (!isDarwin) {
      environment.etc."pi/pi.json" = mkIf cfg.enable { source = policyFile; };
    })

    # Not under /etc, so linked by the activation script, which also removes
    # its own link again once the module is disabled.
    (optionalAttrs isDarwin {
      system.activationScripts.extraActivation.text =
        if cfg.enable then
          ''
            if [ -e "${darwinPolicy}" ] && [ ! -L "${darwinPolicy}" ]; then
              echo "pi-roam: ${darwinPolicy} exists and is not Nix's; move it away" >&2
              exit 1
            fi
            mkdir -p "/Library/Application Support/Pi"
            ln -sfn ${policyFile} "${darwinPolicy}"
          ''
        else
          ''
            case "$(readlink "${darwinPolicy}" 2>/dev/null)" in
              /nix/store/*-pi-roam-policy.json) rm "${darwinPolicy}" ;;
            esac
          '';
    })
  ];
}
