# pkgsnix

Nix packages, overlays, and modules for macOS and Linux.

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

Install Nix with flakes enabled:
[Determinate Nix](https://docs.determinate.systems), which the checks and
modules are tested with, or another Nix. Then try a package without
installing it:

```sh
nix run github:xr3t/pkgsnix#codex -- --version
```

Add the flake as an input and its overlay to nixpkgs, then use packages as
`pkgs.xr3t.<name>`. The flake takes nixpkgs, nix-darwin and Home Manager
from FlakeHub; `follows` makes it use the configuration's own:

```nix
inputs = {
  nixpkgs.url = "https://flakehub.com/f/NixOS/nixpkgs/0.1";
  xr3t = {
    url = "github:xr3t/pkgsnix";
    inputs.nixpkgs.follows = "nixpkgs";
    # Used only by the flake's checks (and determinate by the nixos-shell
    # guest); follow them to keep one copy in the lock file:
    # inputs.nix-darwin.follows = "nix-darwin";
    # inputs.home-manager.follows = "home-manager";
    # inputs.determinate.follows = "determinate";
  };
};
```

```nix
nixpkgs.overlays = [ xr3t.overlays.default ];
environment.systemPackages = [ pkgs.xr3t.codex ];
```

The [package table](pkgs/README.md) lists every package, the systems it runs
on (Apple Silicon macOS, x86_64 and aarch64 Linux) and its modules; each
package's README shows how to set it up.

Through the overlay, packages are built against the configuration's own
nixpkgs, which has to allow the unfree ones
(`nixpkgs.config.allowUnfreePredicate`). `xr3t.packages.<system>.<name>` is
built against the flake's pinned nixpkgs, with them allowed.

## Modules

| Output | For | Holds |
|---|---|---|
| `darwinModules.<name>` | nix-darwin | launchd daemons, and apps that must sit in `/Applications` (`google-drive`, `santa`, `microsoft-office`) |
| `nixosModules.<name>` | NixOS | systemd services |
| `homeManagerModules.<name>` | Home Manager | per-user settings and services, and `read-only-apps`, which keeps Home Manager's copies of macOS apps read-only ([modules/](modules/README.md#read-only-apps)) |

On NixOS, import `xr3t.nixosModules.<name>` and enable it. `tailscale` has
no module here: it runs under nixpkgs' `services.tailscale`, with its
`package` set to this flake's.

### nix-darwin

The modules are checked on a nix-darwin system running Determinate Nix, with
Determinate's nix-darwin module (`determinate.url =
"https://flakehub.com/f/DeterminateSystems/determinate/3"`), which leaves
`/etc/nix/nix.conf` to Determinate Nix; with another Nix, leave out the
`determinate` lines:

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

### Ubuntu and other Linux distributions

Add packages to a profile (`nix profile add github:xr3t/pkgsnix#codex`) or
use standalone Home Manager:

```nix
homeConfigurations.alice = home-manager.lib.homeManagerConfiguration {
  pkgs = import nixpkgs {
    system = "x86_64-linux";
    overlays = [ xr3t.overlays.default ];
  };
  modules = [
    # With Determinate Nix only: Nix comes from Determinate, not Home Manager.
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
  `cloudflare-warp`, `littlesnitch`, `1mcp`, `tailscale`, `rex`) aren't set
  up; the units have to come from elsewhere, such as upstream's installer.
  User services from Home Manager modules (`services.nullclaw`,
  `services.rex`) run as on NixOS.
- Programs from Nix don't see the distribution's OpenGL and Vulkan drivers
  until `targets.genericLinux.enable`'s activation `sudo` command has linked
  Nix's into `/run/opengl-driver`; the GUI apps and `llama`'s Vulkan backend
  need it.
- Ubuntu 23.10 and later restrict the unprivileged user namespaces that
  sandboxes from the Nix store rely on: see
  [helium](pkgs/helium/README.md#ubuntu) and [claude-code](pkgs/claude-code)
  for the AppArmor profile each needs.

## Updates

Packages follow their upstream releases automatically, and the pinned nixpkgs
is bumped weekly. Pick them up with `nix flake update xr3t`.

Self-updates, update checks and telemetry are turned off wherever the program
allows it; each package's README says how.

## Questions

**How is this different from upstream's own Nix flake?** Where upstream
ships one, the package and its modules here are built from it, pinned to the
same release (`hermes-agent`, `rex`): the options are upstream's, and
`pkgs.xr3t.<name>` and `<kind>Modules.<name>` stay the way to use them. What
this flake adds is one input for every package, updates on its schedule, and
self-update, update checks and telemetry turned off.

**Does the overlay replace anything in nixpkgs?** No. It only adds
`pkgs.xr3t`; `pkgs.codex` and every other nixpkgs attribute stay nixpkgs'.

**How quickly do new releases arrive?** The update workflow runs twice a
day. Most updates land on `main` as soon as they build; those of packages
that run as root or with the user's access go through a pull request and
land once every system's checks pass. A package still behind after a day
can be reported as an issue.

**How is one version kept, or an update rolled back?** `nix flake update
xr3t` moves every package at once, and the configuration's own generations
(or `nix profile rollback`) undo it. To hold a package back, add the flake a
second time at an older commit and take that package from it:

```nix
inputs.xr3t-pinned.url = "github:xr3t/pkgsnix/<commit>";
# ...
environment.systemPackages = [ xr3t-pinned.packages.${pkgs.stdenv.hostPlatform.system}.codex ];
```

**Why does evaluation fail with "has an unfree license"?** The overlay
builds against the configuration's nixpkgs, which refuses unfree packages
until they are allowed, by name:

```nix
nixpkgs.config.allowUnfreePredicate =
  pkg: builtins.elem (lib.getName pkg) [ "claude-code" "rex" ];
```

`xr3t.packages.<system>.<name>` allows them already.

**Does anything get compiled?** Almost never: most packages are upstream's
binaries, downloaded and checked. The two that compile for minutes,
`hermes-agent` and `llama`, are in the `ret.cachix.org` cache (see
[hermes-agent](pkgs/hermes-agent/README.md#usage) for its key). `llama`
is fetched from it as `xr3t.packages.<system>.llama` while the input keeps
the flake's own nixpkgs (no `follows`); through the overlay it is built
against the configuration's nixpkgs, and compiled.

**Intel Macs or 32-bit Linux?** Not built or checked: the flake's systems
are Apple Silicon macOS and x86_64 and aarch64 Linux, and each package
covers those of them upstream ships a native binary for, as the package
table lists.

**Lix, or Nix without Determinate?** Any Nix with flakes works. CI and the
module checks run Determinate Nix, so the `determinate` lines in the
examples above are optional.

**Can packages be used without the overlay?** Yes: as
`xr3t.packages.<system>.<name>`, built against the flake's pinned nixpkgs,
or straight from the command line (`nix run`, `nix profile add`).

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
