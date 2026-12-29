self:
{
  config,
  lib,
  pkgs,
  ...
}:

# Pi Roam's own config (pi.json) from Nix, and its server as a user service: a
# systemd user unit on Linux, a LaunchAgent on macOS, both running `pi-roam
# server`, the foreground server, from the installed package. With it,
# unless turned off, pi-env's Radius agent, run from the package instead of from
# the copy and by the service `pi-env install` would set up.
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

  piEnvTarget =
    {
      aarch64-darwin = "darwin-arm64";
      aarch64-linux = "linux-arm64";
      x86_64-linux = "linux-x64";
    }
    .${pkgs.stdenv.hostPlatform.system};
  # Where pi-env keeps the enrollment (it reads no XDG variable), and the
  # service its own `install` sets up.
  piEnvData = if isDarwin then "Library/Application Support/Pi/env" else ".local/share/pi/env";
  piEnvOwnService =
    if isDarwin then "Library/LaunchAgents/dev.pi.env.plist" else ".config/systemd/user/pi-env.service";
  # Waits for the app to enroll the device, and as long as pi-env's own
  # service is there: two agents would take the relay from each other.
  agentLauncher = pkgs.writeShellScript "pi-roam-agent" ''
    set -eu
    own="$HOME/${piEnvOwnService}"
    if [ -e "$own" ]; then
      echo "pi-roam-agent: waiting, as pi-env's own service is installed: $own" >&2
    fi
    until [ -e "$HOME/${piEnvData}/credentials.json" ] && [ ! -e "$own" ]; do
      sleep 5
    done
    exec ${cfg.package}/lib/pi-roam/pi-env/pi-env-${piEnvTarget}/pi-env agent
  '';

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
    ${optionalString service.agent.enable ''
      # Not while pi-env's own service runs the agent: an update of the agent
      # would stop that service for good.
      if [ ! -e "$HOME/${piEnvOwnService}" ]; then
        export PI_ROAM_AGENT_NO_SERVICE=1
      fi
    ''}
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
      agent.enable = mkOption {
        type = types.bool;
        default = true;
        description = ''
          Whether the Radius agent (pi-env) runs from the package, as a user
          service next to the server's. It starts once the app has added the
          device to Radius, and lets the account's other Pis run commands on it
          as the user. `false` leaves the agent to `pi-env install`, which runs
          a copy in the home directory.
        '';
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

    # The restart settings are those of the service `pi-env install` sets up.
    (mkIf (service.enable && service.agent.enable && isLinux) {
      systemd.user.services.pi-roam-agent = {
        Unit = {
          Description = "Pi Roam's Radius agent (pi-env)";
          After = [ "network-online.target" ];
          Wants = [ "network-online.target" ];
        };
        Service = {
          ExecStart = "${agentLauncher}";
          Restart = "always";
          RestartSec = 2;
        };
        Install.WantedBy = [ "default.target" ];
      };
    })

    (mkIf (service.enable && service.agent.enable && isDarwin) {
      launchd.agents.pi-roam-agent = {
        enable = true;
        config = {
          ProgramArguments = [ "${agentLauncher}" ];
          RunAtLoad = true;
          KeepAlive = true;
          ThrottleInterval = 5;
          StandardOutPath = "${config.home.homeDirectory}/Library/Logs/pi-roam-agent.log";
          StandardErrorPath = "${config.home.homeDirectory}/Library/Logs/pi-roam-agent.log";
        };
      };
    })
  ];
}
