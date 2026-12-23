self:
{
  config,
  lib,
  pkgs,
  ...
}:

# Pi Roam's own config (pi.json) from Nix, and its server as a user service: a
# systemd user unit on Linux, a LaunchAgent on macOS, both running `pi-roam
# server`, the foreground server, from the installed package.
let
  inherit (lib)
    literalExpression
    mkDefault
    mkEnableOption
    mkIf
    mkMerge
    mkOption
    optionalString
    types
    ;
  cfg = config.programs.pi-roam;
  service = config.services.pi-roam;
  inherit (pkgs.stdenv.hostPlatform) isDarwin isLinux;
  format = pkgs.formats.json { };
  settingsFile = format.generate "pi-roam-settings.json" cfg.settings;
  # Where Pi Roam looks for the Pi's config on each system.
  configPath = "pi/server/${cfg.pi}/pi.json";

  # The agent runs commands, so the service gets the user's profiles on PATH.
  path = lib.concatStringsSep ":" [
    "${config.home.profileDirectory}/bin"
    "/run/current-system/sw/bin"
    "/usr/local/bin"
    "/usr/bin"
    "/bin"
    "/usr/sbin"
    "/sbin"
  ];
  launcher = pkgs.writeShellScript "pi-roam-service" ''
    set -eu
    export PATH=${lib.escapeShellArg path}
    ${lib.toShellVars service.environment}
    ${lib.concatMapStrings (name: "export ${name}\n") (builtins.attrNames service.environment)}
    ${optionalString (service.environmentFile != null) ''
      if [ -r ${lib.escapeShellArg service.environmentFile} ]; then
        set -a; . ${lib.escapeShellArg service.environmentFile}; set +a
      fi
    ''}
    exec ${cfg.package}/bin/pi-roam server --pi ${lib.escapeShellArg cfg.pi}
  '';
in
{
  options = {
    programs.pi-roam = {
      enable = mkEnableOption "Pi Roam, with its config from Nix";
      package = mkOption {
        type = types.package;
        default = self.packages.${pkgs.stdenv.hostPlatform.system}.pi-roam;
        defaultText = literalExpression "xn4n.packages.\${pkgs.stdenv.hostPlatform.system}.pi-roam";
        description = "Pi Roam package to install.";
      };
      pi = mkOption {
        type = types.strMatching "[A-Za-z0-9._-]+";
        default = "default";
        description = "Name of the Pi whose config and service Nix manages.";
      };
      settings = mkOption {
        inherit (format) type;
        default = { };
        example = {
          port = 4800;
          plugins.off = [ "example" ];
        };
        description = ''
          The Pi's `pi.json` (`port`, `plugins`, `kinds`), written read-only.
          `plugins.updateChecks` defaults to `false`. The store is
          world-readable: no tokens or keys here.
        '';
      };
    };
    services.pi-roam = {
      enable = mkEnableOption "the Pi Roam server as a user service (runs an AI agent as the user)";
      environment = mkOption {
        type = types.attrsOf types.str;
        default = { };
        example = {
          PI_ROAM_MODEL_CATALOG = "https://models.example.com";
        };
        description = "Environment variables of the server.";
      };
      environmentFile = mkOption {
        type = types.nullOr types.str;
        default = null;
        description = "KEY=value file loaded into the server's environment, for secrets.";
      };
    };
  };

  config = mkMerge [
    (mkIf service.enable { programs.pi-roam.enable = true; })

    (mkIf cfg.enable {
      home.packages = [ cfg.package ];
      programs.pi-roam.settings.plugins.updateChecks = mkDefault false;
    })

    (mkIf (cfg.enable && isLinux) {
      xdg.configFile.${configPath}.source = settingsFile;
    })
    # macOS: ~/.config whatever XDG says, as the LaunchAgent has no XDG_*.
    (mkIf (cfg.enable && isDarwin) {
      home.file.".config/${configPath}".source = settingsFile;
    })

    (mkIf (service.enable && isLinux) {
      systemd.user.services.pi-roam = {
        Unit = {
          Description = "Pi Roam server";
          After = [ "network.target" ];
          X-Restart-Triggers = [ "${settingsFile}" ];
        };
        Service = {
          ExecStart = "${launcher}";
          # The server exits to ask for a restart (the Plugins page).
          Restart = "always";
          RestartSec = 3;
        };
        Install.WantedBy = [ "default.target" ];
      };
    })

    (mkIf (service.enable && isDarwin) {
      launchd.agents.pi-roam = {
        enable = true;
        config = {
          ProgramArguments = [ "${launcher}" ];
          RunAtLoad = true;
          KeepAlive = true;
          StandardOutPath = "${config.home.homeDirectory}/Library/Logs/pi-roam.log";
          StandardErrorPath = "${config.home.homeDirectory}/Library/Logs/pi-roam.log";
        };
      };
    })
  ];
}
