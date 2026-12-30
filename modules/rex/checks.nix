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
  # Home Manager applies its own assertions when evaluating the config.
  rejects = cfg: !(builtins.tryEval cfg.assertions).success;
in
assert lib.count (name: name == "rex-app") (packages app) == 1 && !app.services.rex.enable;
assert linuxServer.services.rex.enable && lib.elem "rex-server" (packages linuxServer);
assert linuxServer.services.rex.package.outPath == self.packages.${linux}.rex-server.outPath;
assert rejects macServer;
assert rejects both;
assert rejects unsupported;
assert !lib.any (lib.hasPrefix "rex") (packages disabled);
assert self.packages.${darwin} ? rex-server && !(self.packages.${linux} ? rex-app);
# The former name.
assert self.legacyPackages.${darwin}.rex.outPath == self.packages.${darwin}.rex-app.outPath;
assert self.legacyPackages.${linux}.rex.outPath == self.packages.${linux}.rex-server.outPath;
pkgs.writeText "rex-home-modes" "ok"
