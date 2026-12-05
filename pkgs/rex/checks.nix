# Evaluate both host profiles without building the other system's packages.
{
  self,
  home-manager,
  pkgsFor,
  pkgs,
}:
let
  inherit (pkgs) lib;
  darwin = "aarch64-darwin";
  linux = pkgs.stdenv.hostPlatform.system;
  evaluate =
    system: rex:
    (home-manager.lib.homeManagerConfiguration {
      pkgs = pkgsFor.${system};
      modules = [
        self.homeManagerModules.rex
        {
          inherit rex;
          home = {
            username = "alice";
            homeDirectory = if system == darwin then "/Users/alice" else "/home/alice";
            stateVersion = "26.05";
          };
        }
      ];
    }).config;
  app = evaluate darwin { enable = true; };
  macServer = evaluate darwin { server.enable = true; };
  linuxServer = evaluate linux { server.enable = true; };
  both = evaluate darwin {
    enable = true;
    server.enable = true;
  };
  unsupported = evaluate linux { enable = true; };
  disabled = evaluate darwin { };
  packages = cfg: map (pkg: pkg.pname or (lib.getName pkg)) cfg.home.packages;
  rejects = cfg: message: lib.any (a: !a.assertion && lib.hasPrefix message a.message) cfg.assertions;
in
assert
  lib.elem "rex-app" (packages app) && !lib.elem "rex" (packages app) && !app.services.rex.enable;
assert
  lib.elem "rex" (packages macServer)
  && !lib.elem "rex-app" (packages macServer)
  && !macServer.services.rex.enable;
assert
  lib.elem "rex" (packages linuxServer)
  && !lib.elem "rex-app" (packages linuxServer)
  && linuxServer.services.rex.enable;
assert rejects both "Rex.app already includes a server.";
assert rejects unsupported "rex.enable installs Rex.app";
assert !lib.elem "rex" (packages disabled) && !lib.elem "rex-app" (packages disabled);
pkgs.writeText "rex-home-modes" "ok"
