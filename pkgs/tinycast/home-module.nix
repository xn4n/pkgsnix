self:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.programs.tinycast;
in
{
  options.programs.tinycast = {
    enable = lib.mkEnableOption "Tinycast, the native macOS launcher";
    package = lib.mkOption {
      type = lib.types.package;
      default = self.packages.${pkgs.stdenv.hostPlatform.system}.tinycast;
      defaultText = lib.literalExpression "xn4n.packages.\${pkgs.stdenv.hostPlatform.system}.tinycast";
      description = "Tinycast package to install.";
    };
    checkUpdates = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Leave Tinycast's automatic update check to its own setting.
        When false, Home Manager turns off the check on every activation.
        Tinycast reads this preference at launch.
      '';
    };
  };

  config = lib.mkMerge [
    (lib.mkIf cfg.enable {
      assertions = [
        {
          assertion = pkgs.stdenv.hostPlatform.system == "aarch64-darwin";
          message = "programs.tinycast requires macOS on Apple Silicon.";
        }
      ];
      home.packages = [ cfg.package ];
      home.activation.tinycastUpdateCheck = lib.mkIf (!cfg.checkUpdates) (
        lib.hm.dag.entryAfter [ "writeBoundary" ] ''
          run /usr/bin/defaults write com.abueammar.tinycast automaticallyCheckForUpdates -bool false
        ''
      );
    })
    (import ../../lib/read-only-app-copies.nix {
      inherit config lib;
      name = "tinycastCopy";
      paths = [ "Tinycast.app" ];
      lock = cfg.enable;
    })
  ];
}
