# The configurations the module checks evaluate, not build (flake.nix:
# checks.<linux>.nixos-modules, darwin-modules, home-modules and
# darwin-home-modules); the cloudflare-warp checks extend the nix-darwin one.
# `skip` names the packages whose modules fetch another flake when evaluated.
{
  self,
  nixpkgs,
  nix-darwin,
  home-manager,
  determinate,
  pkgsFor,
  skip,
}:
let
  inherit (nixpkgs) lib;

  # The modules of one kind, but those that fetch another flake when
  # evaluated (hermes-agent: upstream's modules).
  modulesToTest = modules: builtins.attrValues (removeAttrs modules skip);
  darwinHome = system: lib.hasSuffix "-darwin" system;
in
{
  # Used by checks.<linux>.nixos-modules: a NixOS system with every NixOS
  # module imported and enabled.
  nixosModulesTest =
    system:
    nixpkgs.lib.nixosSystem {
      modules = modulesToTest self.nixosModules ++ [
        (
          { pkgs, ... }:
          {
            nixpkgs.hostPlatform = system;
            boot.loader.grub.enable = false;
            fileSystems."/" = {
              device = "none";
              fsType = "tmpfs";
            };
            system.stateVersion = "25.11";
            users.users.alice.isNormalUser = true;
            # Unfree, through the overlay: nixosModules.default allows it.
            environment.systemPackages = [ pkgs.xn4n.rex ];
            programs.herdr.enable = true;
            programs.pi-roam.enable = true;
            services = {
              "1mcp" = {
                enable = true;
                user = "alice";
                settings.mcpServers = { };
              };
              cloudflare-warp.enable = true;
              dnscrypt-proxy = {
                enable = true;
                settings.sources.public-resolvers.refresh_delay = 48;
              };
              littlesnitch.enable = true;
              rayfish.enable = true;
              rex.enable = true;
              # nixpkgs' module, running this flake's package and its unit.
              tailscale = {
                enable = true;
                package = self.packages.${system}.tailscale;
              };
            };
          }
        )
      ];
    };

  # Used by checks.<linux>.darwin-modules: a nix-darwin system (Apple
  # Silicon) running Determinate Nix, with every nix-darwin module
  # imported and enabled.
  darwinModulesTest = nix-darwin.lib.darwinSystem {
    modules = modulesToTest self.darwinModules ++ [
      determinate.darwinModules.default
      (
        { pkgs, ... }:
        {
          # Determinate Nix manages /etc/nix/nix.conf, not nix-darwin.
          determinateNix.enable = true;
          nixpkgs.hostPlatform = "aarch64-darwin";
          system.stateVersion = 6;
          system.primaryUser = "alice";
          # Unfree, through the overlay: darwinModules.default allows it.
          environment.systemPackages = [ pkgs.xn4n.claude-desktop ];
          programs = {
            brew.enable = true;
            chatgpt = {
              manageUpdates = true;
              requirements.features = {
                in_app_updates = true;
                daemon_updates = true;
                in_app_browser = false;
              };
            };
            google-drive.enable = true;
            herdr.enable = true;
            pi-roam.enable = true;
            # PowerPoint left off, so the selection is exercised too.
            microsoft-office = {
              word.enable = true;
              excel.enable = true;
            };
          };
          services = {
            cloudflare-warp.enable = true;
            dnscrypt-proxy = {
              enable = true;
              settings.sources.public-resolvers.refresh_delay = 48;
            };
            rayfish.enable = true;
            santa.enable = true;
          };
        }
      )
    ];
  };

  # Used by checks.<linux>.home-modules (this Linux system: a standalone
  # Home Manager, as on Ubuntu) and darwin-home-modules (macOS), with
  # Determinate Nix's module (Nix comes from Determinate, not Home
  # Manager): every Home Manager module imported, and those for the
  # system enabled.
  homeModulesTest =
    system:
    home-manager.lib.homeManagerConfiguration {
      pkgs = pkgsFor.${system};
      modules = modulesToTest self.homeManagerModules ++ [
        determinate.homeManagerModules.default
        {
          home = {
            username = "alice";
            homeDirectory = if darwinHome system then "/Users/alice" else "/home/alice";
            stateVersion = "25.11";
          };
          programs = {
            codex.enable = true;
            # Home Manager's own module, which homeManagerModules.firefox
            # extends.
            firefox.enable = true;
            helium.enable = true;
            muxin.enable = true;
            pi-roam.enable = true;
            # Home Manager writes ~/.ssh/config, where programs.rex adds its
            # ssh guard, only with this.
            ssh = {
              enable = true;
              enableDefaultConfig = false;
            };
            zed-editor.enable = true;
          };
          programs.optmem = {
            enable = true;
            memoryDir = "/home/alice/memory";
          };
          services.nullclaw.enable = true;
          services.pi-roam = {
            enable = true;
            agent.enable = true;
          };
          rex = {
            enable = darwinHome system;
            server.enable = !darwinHome system;
          };
        }
        # The Linux default Home Manager keeps for a stateVersion before
        # 26.05, set so it doesn't warn about the new XDG default.
        (lib.optionalAttrs (!darwinHome system) {
          programs.firefox.configPath = ".mozilla/firefox";
        })
        (lib.optionalAttrs (darwinHome system) {
          programs = {
            kiri.enable = true;
            tinycast.enable = true;
            whatsapp.enable = true;
          };
          targets.darwin.copyApps.readOnly = true;
        })
      ];
    };
}
