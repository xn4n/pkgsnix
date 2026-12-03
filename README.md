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
# Allow every unfree package of this flake (Claude Code, Rex, Chrome, ...).
nixpkgs.config.allowUnfreePredicate =
  pkg: builtins.elem (lib.getName pkg) xr3t.lib.unfreePackages;
environment.systemPackages = [ pkgs.xr3t.codex ];
```

The [package table](pkgs/README.md) lists every package, the systems it runs
on (Apple Silicon macOS, x86_64 and aarch64 Linux) and its modules; each
package's README shows how to set it up.

Through the overlay, packages are built against the configuration's own
nixpkgs, which has to allow the unfree ones: `xr3t.lib.unfreePackages`
lists them all. `xr3t.packages.<system>.<name>` is built against the flake's
pinned nixpkgs, with them allowed.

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

**What is this flake for?** One input that gathers prebuilt apps and
upstream's own flakes, so a configuration adds `github:xr3t/pkgsnix` once
instead of an input per program. Each package is upstream's release as
published, looked for twice a day; where upstream ships a Nix flake, the
package and its modules are built from it at the same release
(`hermes-agent`, `rex`).

**Follow nixpkgs or not?** The flake's own nixpkgs is FlakeHub's `0.1`, the
one the checks run against.

- With `inputs.nixpkgs.follows`, the configuration's nixpkgs builds
  everything: one nixpkgs in the lock and in the store. Where that nixpkgs is
  FlakeHub's `0.1` too, only its revision differs from the checked one.
- Without it, `xr3t.packages.<system>.<name>` is exactly what CI built and
  cached, at the cost of a second nixpkgs in the lock and the store.

On macOS no package compiles, so following costs nothing. On Linux it
decides whether the compiled packages come from the cache (next questions).

**Does anything compile locally?** Not on macOS: every package there is
upstream's binary, downloaded and checked against its hash. On Linux,
`hermes-agent` (x86_64 only) is built from upstream's own lock whatever the configuration
follows, and comes from `ret.cachix.org`. `llama` comes from it as
`xr3t.packages.<system>.llama` without `follows`; with `follows`, or
through the overlay, it compiles. The `nixos-shell` guest is in the cache
for the flake's own lock only: run it from the flake
(`nix run github:xr3t/pkgsnix/<commit>#nixos-shell`), not from a
configuration that follows nixpkgs. The cache:

```nix
nix.settings = {
  extra-substituters = [ "https://ret.cachix.org" ];
  extra-trusted-public-keys = [ "ret.cachix.org-1:HMnojVQWxSIXaxj3+q1s3RzzCPXXIIamAMCYeMEcNP8=" ];
};
```

**Why does evaluation fail with "has an unfree license"?** The overlay
builds against the configuration's nixpkgs, which refuses unfree packages
until they are allowed: the `allowUnfreePredicate` line of the quick start
allows all of this flake's. A configuration with unfree packages of its own
adds their names to the list
(`xr3t.lib.unfreePackages ++ [ "slack" ]`). `xr3t.packages.<system>.<name>`
and `nix run` allow them already.

**Does the overlay replace anything in nixpkgs?** No. It only adds
`pkgs.xr3t`; `pkgs.codex` and every other nixpkgs attribute stay nixpkgs'.

**How is a version held back or rolled back?** Through the configuration's
own `flake.lock`: `nix flake update xr3t` moves every package at once, and
reverting the lock or switching to an earlier generation undoes it. A URL
with a commit (`github:xr3t/pkgsnix/<commit>`) holds the whole flake there.

**Which systems?** Apple Silicon macOS and x86_64 and aarch64 Linux, each
package on those its upstream ships a native binary for (the package
table). Intel Macs are not built.

**Which Nix?** CI, the checks and the module examples use Determinate Nix.
Another Nix with flakes enabled installs the packages too, but isn't
checked; leave out the `determinate` lines with it.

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
