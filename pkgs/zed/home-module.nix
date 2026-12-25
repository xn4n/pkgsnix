self:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.programs.zed-editor;
in
# Extend Home Manager's existing Zed module; its userSettings remain available.
{
  programs.zed-editor.package = lib.mkDefault self.packages.${pkgs.stdenv.hostPlatform.system}.zed;
  programs.zed-editor.userSettings = lib.mkIf cfg.enable {
    auto_update = lib.mkDefault false;
    telemetry = {
      diagnostics = lib.mkDefault false;
      metrics = lib.mkDefault false;
    };
  };

  # Zed.app opened from Finder or the Dock doesn't pass the launcher, and its
  # "Check for Updates" ignores auto_update: it would install over Home
  # Manager's writable copy of the app.
  launchd.agents.zed-update-explanation =
    lib.mkIf
      (cfg.enable && pkgs.stdenv.hostPlatform.isDarwin && !(cfg.userSettings.auto_update or false))
      {
        enable = true;
        config = {
          ProgramArguments = [
            "/bin/launchctl"
            "setenv"
            "ZED_UPDATE_EXPLANATION"
            "Zed updates are managed by Nix; update the flake and rebuild the configuration."
          ];
          RunAtLoad = true;
        };
      };
}
