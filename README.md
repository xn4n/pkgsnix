# Flakes

Nix packages by `Prompter`: upstream's own releases of apps and command-line
tools (AI agents, browsers, editors, VPNs, macOS apps), pinned by hash,
checked against upstream's signatures and checksums where it publishes them,
and updated automatically, with their self-updates and telemetry turned off.
The [package table](pkgs/README.md) lists them all.

> [!WARNING]
> **DYOR (Do Your Own Research).** These packages are written largely with AI
> agents and provided as-is, without warranty. Upstream binaries are fetched
> from their official release pages and pinned by hash, but that only proves
> the download is unchanged, not that the program is safe. Read the package
> definition and the upstream project before installing, especially anything
> that runs as a system service or with root privileges.
>
> See [SECURITY.md](SECURITY.md) for what the pins and checks cover, and to
> report a vulnerability.

## Quick start

1. Install Nix with flakes enabled, for example
   [Determinate Nix](https://docs.determinate.systems), which the flake's
   checks assume.
2. Try a package without installing it:

   ```sh
   nix run github:xr3t/flakes#codex -- --version
   ```

3. Find the package in the [package table](pkgs/README.md): which systems
   it runs on, and whether it has a module. Its README shows how to install
   and configure it.
4. Add the flake to a configuration's inputs and its overlay to nixpkgs, then
   use packages as `pkgs.xr3t.<name>`:

   ```nix
   {
     inputs = {
       nixpkgs.url = "https://flakehub.com/f/NixOS/nixpkgs/0.1";
       xr3t = {
         url = "github:xr3t/flakes";
         inputs.nixpkgs.follows = "nixpkgs";
       };
     };
   }
   ```

   ```nix
   # In a NixOS or nix-darwin configuration in that flake, where `xr3t` is
   # the input:
   nixpkgs.overlays = [ xr3t.overlays.default ];
   environment.systemPackages = [ pkgs.xr3t.codex ];
   ```

   Full examples for [nix-darwin](#nix-darwin), [NixOS](#nixos) and
   [Home Manager](#ubuntu-and-other-linux-distributions) follow below.

Systems: Apple Silicon macOS (`aarch64-darwin`), and Linux on `x86_64` and
`aarch64`. A package that doesn't run on a system is left out of that
system's packages.

## Using packages

There are two ways to get a package:

| | Overlay: `pkgs.xr3t.<name>` | Flake: `xr3t.packages.<system>.<name>` |
|---|---|---|
| Built against | the configuration's own nixpkgs | this flake's pinned nixpkgs |
| Unfree packages | allowed by the configuration's nixpkgs config | allowed |
| Best for | system and Home Manager configurations | `nix run`, `nix profile add`, one-off use |

Through the overlay, unfree packages (marked in the
[package table](pkgs/README.md)) need the configuration's nixpkgs to allow
them, for example:

```nix
nixpkgs.config.allowUnfreePredicate =
  pkg: builtins.elem (lib.getName pkg) [ "claude-code" ];
```

A few need more than their own name (`firefox` also `firefox-unwrapped`);
their README says so.

The flake's `nix-darwin`, `home-manager` and `determinate` inputs only serve
its own checks (and `determinate` the `nixos-shell` guest), so they are
never fetched otherwise. To keep one copy of each in the lock file anyway,
point them at the configuration's own with `follows`:

```nix
xr3t.inputs.nix-darwin.follows = "nix-darwin";
xr3t.inputs.home-manager.follows = "home-manager";
xr3t.inputs.determinate.follows = "determinate";
```

## Modules

Some packages ship modules that install and configure them, for example to
run a system service or keep an app's update check off:

| Output | For | Holds |
|---|---|---|
| `darwinModules.<name>` | nix-darwin | launchd daemons, and apps that must sit in `/Applications` (`google-drive`, `santa`, `microsoft-office`) |
| `nixosModules.<name>` | NixOS | systemd services |
| `homeManagerModules.<name>` | Home Manager | per-user settings and services, and `read-only-apps`, which keeps Home Manager's copies of macOS apps read-only ([modules/](modules/README.md#read-only-apps)) |

Import a module, then enable it; its package defaults to this flake's.
Each module's options are in its package's README.

### nix-darwin

The modules are checked on a nix-darwin system running Determinate Nix, with
Determinate's nix-darwin module (`determinate.url =
"https://flakehub.com/f/DeterminateSystems/determinate/3"`), which leaves
`/etc/nix/nix.conf` to Determinate Nix:

```nix
darwinConfigurations.example = nix-darwin.lib.darwinSystem {
  modules = [
    determinate.darwinModules.default
    xr3t.darwinModules.rayfish
    (
      { pkgs, ... }:
      {
        determinateNix.enable = true;
        nixpkgs.hostPlatform = "aarch64-darwin";
        nixpkgs.overlays = [ xr3t.overlays.default ];
        environment.systemPackages = [ pkgs.xr3t.ghostty ];
        services.rayfish.enable = true;
      }
    )
  ];
};
```

macOS apps such as `firefox`, `kiri` and `whatsapp` have Home Manager
modules instead, for nix-darwin's Home Manager module or a standalone Home
Manager.

### NixOS

```nix
nixosConfigurations.example = nixpkgs.lib.nixosSystem {
  modules = [
    xr3t.nixosModules.rayfish
    (
      { pkgs, ... }:
      {
        nixpkgs.overlays = [ xr3t.overlays.default ];
        environment.systemPackages = [ pkgs.xr3t.codex ];
        services.rayfish.enable = true;
      }
    )
  ];
};
```

`tailscale` has no module here: it runs under nixpkgs' own
`services.tailscale`, with its `package` set to this flake's.

### Ubuntu and other Linux distributions

Install packages into a profile:

```sh
nix profile add github:xr3t/flakes#codex
```

or use standalone Home Manager with this flake's `homeManagerModules`:

```nix
homeConfigurations.alice = home-manager.lib.homeManagerConfiguration {
  pkgs = import nixpkgs {
    system = "x86_64-linux";
    overlays = [ xr3t.overlays.default ];
  };
  modules = [
    # With Determinate Nix: Nix comes from Determinate, not Home Manager.
    determinate.homeManagerModules.default
    xr3t.homeManagerModules.helium
    (
      { pkgs, ... }:
      {
        home = {
          username = "alice";
          homeDirectory = "/home/alice";
          stateVersion = "25.11";
          packages = [ pkgs.xr3t.codex ];
        };
        targets.genericLinux.enable = true;
        programs.helium.enable = true;
      }
    )
  ];
};
```

Differences from NixOS:

- `nixosModules` don't apply, so the system services (`rayfish`,
  `cloudflare-warp`, `littlesnitch`, `1mcp`, `tailscale`) aren't set up.
  Their binaries run, but the system units have to come from elsewhere, such
  as upstream's own package or installer. User services from Home Manager
  modules (`services.nullclaw`) run under the systemd user manager as on
  NixOS.
- Programs from Nix don't see the distribution's OpenGL and Vulkan drivers.
  With `targets.genericLinux.enable`, Home Manager links Nix's drivers into
  `/run/opengl-driver` once the `sudo` command it prints on activation has
  run (see Home Manager's manual, "GPU on non-NixOS systems"). The GUI apps
  and `llama`'s Vulkan backend need this.
- Ubuntu 23.10 and later restrict unprivileged user namespaces through
  AppArmor, which sandboxes from the Nix store rely on (there are no setuid
  helpers in it): see [helium](pkgs/helium/README.md#ubuntu) and
  [claude-code](pkgs/claude-code) for the profile each needs.

## Outputs

- `packages.<system>.<name>`: only the packages that run on `<system>`
- `overlays.default`: adds `pkgs.xr3t.<name>`
- `darwinModules.<name>`, `nixosModules.<name>`, `homeManagerModules.<name>`:
  see [Modules](#modules)
- `checks`, `formatter`, `devShells`: for working on this flake (below)

## Updates

Packages follow their upstream releases automatically, and the pinned nixpkgs
is bumped weekly. Pick them up with `nix flake update xr3t`.

Self-updates, update checks and telemetry are turned off wherever the program
allows it; each package's README says what is off and how to turn it back
on.

## Working on this flake

- `checks.<system>`: every package built (but the rolling `ghostty-tip`,
  the heavy Office apps and `nixos-shell`, which their own workflows build),
  every `.nix` file formatted, the scripts and workflows linted, and the
  modules evaluated. Run them with `nix flake check`.
- `formatter`: `nixfmt`, for `nix fmt`.
- `devShells.<system>.default`: the tools the checks run (nixfmt,
  shellcheck, actionlint, jq, Python), for `nix develop`.

[LAYOUT.md](LAYOUT.md) says what each file is for, and
[AGENTS.md](AGENTS.md) holds the conventions for changes.

## References

This flake grew out of three projects:

- [nixpkgs](https://github.com/NixOS/nixpkgs/tree/master/pkgs): its package
  tree, one directory per package with a `package.nix` (`pkgs/by-name`),
  `meta.platforms` and an update script beside it, which `pkgs/` here follows.
- [Homebrew](https://brew.sh): its formulae and casks, which install
  upstream's own app bundles and binaries; this flake installs them
  declaratively through Nix instead, with their self-update turned off.
- [numtide/llm-agents.nix](https://github.com/numtide/llm-agents.nix): Nix
  packages for AI coding agents and their tools. `verify/codesign-check.py`
  builds on its `codesignCheckHook`, which checks macOS code signatures
  without macOS.

## License

Each packaged program keeps its own license, set by its authors. All product
names, logos and trademarks belong to their respective owners and creators.
This repository is not affiliated with or endorsed by them.
