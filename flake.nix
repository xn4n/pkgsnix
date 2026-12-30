{
  description = "Nix packages, overlays, and modules";

  inputs = {
    # Nixpkgs from FlakeHub: 0.1 is the rolling release of nixos-unstable.
    nixpkgs.url = "https://flakehub.com/f/NixOS/nixpkgs/0.1";
    nixos-shell = {
      url = "github:Mic92/nixos-shell";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Only the module checks use these three (checks.<linux>.darwin-modules,
    # home-modules, darwin-home-modules), and `determinate` also the
    # nixos-shell guest: the other packages, the overlay and the modules
    # themselves don't, so they are fetched only when those are evaluated. A
    # consumer can point them at its own with `follows` to keep one copy.
    nix-darwin = {
      url = "https://flakehub.com/f/nix-darwin/nix-darwin/0.1";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "https://flakehub.com/f/nix-community/home-manager/0.1";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Determinate Nix's nix-darwin, Home Manager and NixOS modules: the module
    # checks evaluate against a system that runs Determinate Nix, and the
    # nixos-shell guest runs it. Its own
    # nixpkgs isn't followed, as upstream recommends: that would miss
    # FlakeHub Cache.
    determinate.url = "https://flakehub.com/f/DeterminateSystems/determinate/3";
  };

  outputs =
    {
      self,
      nixpkgs,
      nix-darwin,
      home-manager,
      determinate,
      nixos-shell,
    }:
    let
      inherit (nixpkgs) lib;

      systems = [
        "aarch64-darwin"
        "aarch64-linux"
        "x86_64-linux"
      ];
      eachSystem = lib.genAttrs systems;

      shellVM = lib.nixosSystem {
        modules = [
          nixos-shell.nixosModules.nixos-shell
          # The upstream launcher adjusts virtiofs flags. Darwin uses 9p.
          # Apply its guest defaults and expose nixpkgs' VM runner directly.
          (nixos-shell + "/share/modules/nixos-shell-config.nix")
          # Determinate Nix in the guest, with its telemetry off by default
          # (pkgs/nixos-shell/vm.nix).
          determinate.nixosModules.default
          ./pkgs/nixos-shell/vm.nix
          {
            nixpkgs.hostPlatform = "aarch64-linux";
            virtualisation.host.pkgs = nixpkgs.legacyPackages.aarch64-darwin;
          }
        ];
      };

      # Packages in the shared scope have a pkgs/<name>/package.nix.
      pkgDirs = lib.filterAttrs (
        name: type: type == "directory" && builtins.pathExists ./pkgs/${name}/package.nix
      ) (builtins.readDir ./pkgs);
      packageFiles = lib.mapAttrs (name: _: ./pkgs/${name}/package.nix) pkgDirs;
      packageNames = builtins.attrNames packageFiles;

      # Unfree packages this flake's own `packages` allow. Overlay users allow
      # them in their own nixpkgs config.
      allowedUnfree = [
        "antigravity-cli"
        "chatgpt"
        "claude-code"
        "claude-desktop"
        "cloudflare-warp"
        "cloudflare-warp-headless"
        "firefox"
        "firefox-unwrapped"
        "google-chrome"
        "google-drive"
        "littlesnitch"
        "microsoft-excel"
        "microsoft-office"
        "microsoft-powerpoint"
        "microsoft-word"
        "optmem"
        "rex-app"
        "rex-server"
        "whatsapp"
      ];

      pkgsFor = eachSystem (
        system:
        import nixpkgs {
          inherit system;
          config.allowUnfreePredicate = pkg: builtins.elem (lib.getName pkg) allowedUnfree;
        }
      );

      # All packages built against `pkgs`, in one scope so they can depend on
      # each other by argument name.
      mkPackagesFor =
        pkgs:
        let
          scope = lib.makeScope pkgs.newScope (
            self: lib.mapAttrs (_: file: self.callPackage file { }) packageFiles
          );
        in
        lib.genAttrs packageNames (name: scope.${name});

      # Former names of renamed packages, kept for the overlay and
      # `nix run`/`nix build`. They are not in `packages`, so checks and
      # updates list each package once.
      aliasesFor =
        packages:
        lib.mapAttrs (old: new: lib.warn "xn4n: ${old} is renamed to ${new}" packages.${new}) {
          nodejs-24-lts = "nodejs_24";
          nodejs-26-lts = "nodejs_26";
          # One package until the app and the server were split.
          rex = if packages.rex-server.stdenv.hostPlatform.isDarwin then "rex-app" else "rex-server";
        };

      # Packages whose evaluation fetches another flake (Hermes). Their
      # platforms are given here, matching their meta.platforms, so listing
      # packages.<system> or using any module never fetches Hermes on other
      # systems.
      fixedPlatforms = {
        hermes-agent = [ "x86_64-linux" ];
      };

      # Only expose packages that build on the given system.
      available =
        system: name: pkg:
        if fixedPlatforms ? ${name} then
          builtins.elem system fixedPlatforms.${name}
        else
          lib.meta.availableOn pkgsFor.${system}.stdenv.hostPlatform pkg && !(pkg.meta.broken or false);

      # Service modules, by file name in pkgs/<name>/: module.nix is exported for
      # both nix-darwin and NixOS, darwin-module.nix / nixos-module.nix for one,
      # home-module.nix for Home Manager.
      modulesFrom =
        file:
        lib.genAttrs (builtins.filter (name: builtins.pathExists ./pkgs/${name}/${file}) (
          builtins.attrNames pkgDirs
        )) (name: import ./pkgs/${name}/${file} self);
      # Rolling builds: upstream replaces the file behind their URL with every
      # build, so a pin fails its hash until the next update. Left out of
      # checks; update.yml builds them when it bumps them.
      rolling = [
        "ghostty-tip"
      ];
      # Heavy builds: each Office app downloads a ~1.4 GB installer and takes
      # ~3 GB built. Left out of checks, so check.yml's macOS job stays small;
      # .github/workflows/microsoft-office.yml builds them on request (a
      # `build-office` label or Run workflow) on pull requests
      # that change them, and update.yml when it bumps them.
      heavy = [
        "microsoft-excel"
        "microsoft-office"
        "microsoft-powerpoint"
        "microsoft-word"
      ];

      # The configurations the module checks evaluate (checks/modules.nix).
      inherit
        (import ./checks/modules.nix {
          inherit
            self
            nixpkgs
            nix-darwin
            home-manager
            determinate
            pkgsFor
            ;
          skip = builtins.attrNames fixedPlatforms;
        })
        nixosModulesTest
        darwinModulesTest
        homeModulesTest
        ;

      # A configuration's drv path as a check: evaluated, not built.
      evaluated =
        pkgs: name: drv:
        pkgs.writeText name (builtins.unsafeDiscardStringContext drv.drvPath);
    in
    {
      nixosConfigurations.nixos-shell = shellVM;

      packages = eachSystem (
        system:
        lib.filterAttrs (available system) (mkPackagesFor pkgsFor.${system})
        // lib.optionalAttrs (system == "aarch64-darwin") {
          # The VM runner, with a Mac folder shared at the guest's
          # /tmp/shared: $SHARED_DIR if set, else /tmp/nixos-shell, created
          # when missing.
          nixos-shell = pkgsFor.aarch64-darwin.writeShellScriptBin "nixos-shell" ''
            export SHARED_DIR="''${SHARED_DIR:-/tmp/nixos-shell}"
            mkdir -p "$SHARED_DIR"
            exec ${shellVM.config.system.build.vm}/bin/run-nixos-shell-vm "$@"
          '';
        }
      );

      # `nix run` and `nix build` look here for a name `packages` lacks.
      legacyPackages = eachSystem (system: aliasesFor self.packages.${system});

      overlays.default = import ./overlays { inherit aliasesFor mkPackagesFor; };

      # The unfree packages' names (lib.getName), for a configuration that
      # uses the overlay to allow them all (modules/overlay.nix does):
      #   nixpkgs.config.allowUnfreePackages = xn4n.lib.unfreePackages;
      # The flake's own packages build with this list, so it holds every
      # unfree package they need.
      lib.unfreePackages = allowedUnfree;

      # The packages' modules, and `default` (modules/overlay.nix): the
      # overlay with this flake's unfree packages allowed. Home Manager has
      # none: with useGlobalPkgs it refuses nixpkgs settings.
      darwinModules =
        modulesFrom "module.nix"
        // modulesFrom "darwin-module.nix"
        // {
          default = import ./modules/overlay.nix self;
        };
      nixosModules =
        modulesFrom "module.nix"
        // modulesFrom "nixos-module.nix"
        // {
          default = import ./modules/overlay.nix self;
          rex = import ./modules/rex/nixos-module.nix self;
        };
      # Home Manager modules of the packages, and those that belong to no one
      # package: read-only-apps, and rex, for rex-app and rex-server.
      homeManagerModules = modulesFrom "home-module.nix" // {
        read-only-apps = import ./modules/read-only-apps.nix;
        rex = import ./modules/rex/home-module.nix self;
      };

      # Every package but the rolling and heavy ones, every .nix file
      # formatted with `nix fmt`, and the cloudflare-warp tests. Apple code
      # signatures run in macOS package install checks only. Linux runs the
      # scripts and workflow lint, checks signature-script sync,
      # and evaluates NixOS, nix-darwin and Home Manager modules. Each check that
      # belongs to one package or folder sits there; those of the whole flake
      # in checks/.
      checks = eachSystem (
        system:
        let
          pkgs = pkgsFor.${system};
        in
        removeAttrs self.packages.${system} (rolling ++ heavy ++ [ "nixos-shell" ])
        // import ./pkgs/cloudflare-warp/checks.nix {
          inherit lib pkgs;
          darwinSystem = darwinModulesTest;
        }
        // {
          openmono-nerd = self.packages.${system}.openmono.override { nerd = true; };
          claude-desktop-registration = import ./pkgs/claude-desktop/checks.nix {
            inherit lib pkgs;
            config = if pkgs.stdenv.hostPlatform.isDarwin then (homeModulesTest system).config else null;
          };
          formatting = pkgs.runCommand "formatting" { nativeBuildInputs = [ pkgs.nixfmt ]; } ''
            find ${self} -name '*.nix' -exec nixfmt --check {} +
            touch "$out"
          '';
        }
        // lib.optionalAttrs (system == "x86_64-linux") {
          hermes-agent-cli = import ./pkgs/hermes-agent/checks.nix {
            inherit pkgs;
            hermes = self.packages.${system}.hermes-agent;
          };
        }
        // lib.optionalAttrs pkgs.stdenv.hostPlatform.isDarwin {
          dnscrypt-proxy-darwin-config = import ./pkgs/dnscrypt-proxy/checks.nix {
            inherit lib pkgs;
            package = self.packages.${system}.dnscrypt-proxy;
            config = darwinModulesTest.config;
          };
          kiri-shell-profiles = import ./pkgs/kiri/tests.nix {
            inherit self home-manager pkgs;
          };
        }
        // lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
          lint = import ./checks/lint.nix { inherit lib pkgs; };
          pkg-signature-sync = import ./verify/pkg-signature-sync.nix { inherit pkgs; };
          dnscrypt-proxy-nixos-config = import ./pkgs/dnscrypt-proxy/checks.nix {
            inherit lib pkgs;
            package = self.packages.${system}.dnscrypt-proxy;
            config = (nixosModulesTest system).config;
          };
          rex-home-modes = import ./modules/rex/checks.nix {
            inherit
              self
              home-manager
              pkgsFor
              pkgs
              ;
          };
          # The modules evaluated in a NixOS system, a nix-darwin system and
          # Home Manager on Linux and macOS (not built): each drv path is its
          # check's only content. The macOS ones are evaluated here, so CI
          # checks them on every change without a macOS runner.
          nixos-modules =
            evaluated pkgs "nixos-modules"
              (nixosModulesTest system).config.system.build.toplevel;
          darwin-modules = evaluated pkgs "darwin-modules" darwinModulesTest.config.system.build.toplevel;
          home-modules = evaluated pkgs "home-modules" (homeModulesTest system).activationPackage;
          darwin-home-modules =
            evaluated pkgs "darwin-home-modules"
              (homeModulesTest "aarch64-darwin").activationPackage;
        }
      );

      # nixfmt over the whole tree: plain `nix fmt` needs no path.
      formatter = eachSystem (system: pkgsFor.${system}.nixfmt-tree);

      # `nix develop`: the tools `checks` run, from the pinned nixpkgs, to run
      # one of them on its own (shellcheck on a script, actionlint on a
      # workflow) without the whole `nix flake check`.
      devShells = eachSystem (
        system:
        let
          pkgs = pkgsFor.${system};
        in
        {
          default = pkgs.mkShellNoCC {
            packages = [
              self.formatter.${system}
              pkgs.nixfmt
              pkgs.shellcheck
              pkgs.actionlint
              pkgs.jq
              pkgs.python3
            ];
          };
        }
      );
    };
}
