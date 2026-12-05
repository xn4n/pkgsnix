# Keep upstream's CLI and Linux service options under their original names.
self:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.rex;
  platform = pkgs.stdenv.hostPlatform;
  appSupported = platform.system == "aarch64-darwin";
  serverSupported = builtins.elem platform.system [
    "aarch64-darwin"
    "aarch64-linux"
    "x86_64-linux"
  ];
in
{
  imports = [ (import "${import ./upstream.nix}/home-manager-module.nix" self) ];

  options.rex = {
    enable = lib.mkEnableOption "Rex.app and its bundled server";
    server.enable = lib.mkEnableOption "the standalone Rex server without Rex.app";
  };

  config = lib.mkMerge [
    {
      assertions = [
        {
          assertion = !(cfg.enable && (cfg.server.enable || config.services.rex.enable));
          message = "Rex.app already includes a server. Choose rex.enable or a standalone Rex service, not both.";
        }
        {
          assertion = !cfg.enable || appSupported;
          message = "rex.enable installs Rex.app and is only supported on Apple Silicon macOS.";
        }
        {
          assertion = !cfg.server.enable || serverSupported;
          message = "rex.server.enable requires Apple Silicon macOS or Linux on x86-64 or ARM64.";
        }
      ];
    }
    (lib.mkIf (cfg.enable && appSupported) {
      home.packages = [ self.packages.${platform.system}.rex-app ];
    })
    (lib.mkIf (cfg.server.enable && serverSupported) {
      programs.rex.enable = true;
      services.rex.enable = lib.mkIf platform.isLinux true;
    })
  ];
}
