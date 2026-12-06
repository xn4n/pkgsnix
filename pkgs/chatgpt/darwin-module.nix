_:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.programs.chatgpt;
  toml = pkgs.formats.toml { };
in
{
  options.programs.chatgpt = {
    manageUpdates = lib.mkEnableOption ''
      managed desktop and shared Codex daemon update policy (independent of
      where the desktop application is installed)
    '';
    requirements = lib.mkOption {
      inherit (toml) type;
      default = { };
      description = ''
        Additional local Codex requirements, merged into the managed system
        requirements file. When manageUpdates is enabled, in_app_updates
        and daemon_updates are forced to false.
      '';
    };
  };

  config = lib.mkIf cfg.manageUpdates {
    environment.etc."codex/requirements.toml".source = toml.generate "codex-requirements.toml" (
      lib.recursiveUpdate cfg.requirements {
        features = {
          in_app_updates = false;
          daemon_updates = false;
        };
      }
    );
  };
}
