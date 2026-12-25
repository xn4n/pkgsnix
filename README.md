# pkgsnix

Try to Nixify everything: Nix packages, overlays, and modules for macOS and Linux.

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
nix run github:xn4n/pkgsnix#codex -- --version
```

Add the flake as an input and its overlay to nixpkgs, then use packages as
`pkgs.xn4n.<name>`. The flake takes nixpkgs, nix-darwin and Home Manager
from FlakeHub; `follows` makes it use the configuration's own:

```nix
inputs = {
  nixpkgs.url = "https://flakehub.com/f/NixOS/nixpkgs/0.1";
  xn4n = {
    url = "github:xn4n/pkgsnix";
    inputs.nixpkgs.follows = "nixpkgs";
    # Used only by the flake's checks (and determinate by the nixos-shell
    # guest); follow them to keep one copy in the lock file:
    # inputs.nix-darwin.follows = "nix-darwin";
    # inputs.home-manager.follows = "home-manager";
    # inputs.determinate.follows = "determinate";
  };
};
```

When FlakeHub publishing is configured for the new owner, the flake is available as
[`xn4n/pkgsnix`](https://flakehub.com/flake/xn4n/pkgsnix), a rolling release
of `main`: `url = "https://flakehub.com/f/xn4n/pkgsnix/0.1";` follows it
like the GitHub URL does.

On nix-darwin and NixOS, one module adds the overlay and allows this
flake's unfree packages (Claude Code, Rex, Chrome, ...):

```nix
imports = [ xn4n.darwinModules.default ]; # NixOS: xn4n.nixosModules.default
environment.systemPackages = [ pkgs.xn4n.codex ];
```

Elsewhere (standalone Home Manager, `import nixpkgs`), the same two
settings:

```nix
nixpkgs.overlays = [ xn4n.overlays.default ];
nixpkgs.config.allowUnfreePackages = xn4n.lib.unfreePackages;
```

The [package table](pkgs/README.md) lists every package, the systems it runs
on (Apple Silicon macOS, x86_64 and aarch64 Linux) and its modules; each
package's README shows how to set it up.

Through the overlay, packages are built against the configuration's own
nixpkgs, which has to allow the unfree ones: `xn4n.lib.unfreePackages`
lists them all. `allowUnfreePackages` adds to the configuration's own
unfree packages and `allowUnfreePredicate` rather than replacing them.
`xn4n.packages.<system>.<name>` is built against the flake's pinned
nixpkgs, with them allowed.

## Modules

| Output | For | Holds |
|---|---|---|
| `darwinModules.default`, `nixosModules.default` | nix-darwin, NixOS | the overlay, with this flake's unfree packages allowed |
| `darwinModules.<name>` | nix-darwin | launchd daemons, and apps that must sit in `/Applications` (`google-drive`, `santa`, `microsoft-office`) |
| `nixosModules.<name>` | NixOS | systemd services |
| `homeManagerModules.<name>` | Home Manager | per-user settings and services, and `read-only-apps`, which keeps Home Manager's copies of macOS apps read-only ([modules/](modules/README.md#read-only-apps)) |

On NixOS, import `xn4n.nixosModules.<name>` and enable it. `tailscale` has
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
    xn4n.darwinModules.default
    xn4n.darwinModules.rayfish
    (
      { pkgs, ... }:
      {
        determinateNix.enable = true;
        nixpkgs.hostPlatform = "aarch64-darwin";
        environment.systemPackages = [ pkgs.xn4n.ghostty ];
        services.rayfish.enable = true;
      }
    )
  ];
};
```

### Ubuntu and other Linux distributions

Add packages to a profile (`nix profile add github:xn4n/pkgsnix#codex`) or
use standalone Home Manager:

```nix
homeConfigurations.alice = home-manager.lib.homeManagerConfiguration {
  pkgs = import nixpkgs {
    system = "x86_64-linux";
    overlays = [ xn4n.overlays.default ];
    config.allowUnfreePackages = xn4n.lib.unfreePackages;
  };
  modules = [
    # With Determinate Nix only: Nix comes from Determinate, not Home Manager.
    determinate.homeManagerModules.default
    xn4n.homeManagerModules.helium
    (
      { pkgs, ... }:
      {
        home = {
          username = "alice";
          homeDirectory = "/home/alice";
          stateVersion = "25.11";
          packages = [ pkgs.xn4n.codex ];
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
is bumped weekly. Pick them up with `nix flake update xn4n`.

A package is marked `pinned` on a platform when Nix controls its version and
updates (no self-update, automatic update check, dynamic code download, or
mutable overwrite). Where a program does not allow that, its README has a
`Not fully Nix-controlled` section that says what escapes and why, and the
[package table](pkgs/README.md) marks it `unpinned` on the platforms
concerned; each package's README says how the rest is turned off.

## Opinionated

This flake is opinionated beyond plain packaging:

- **Purely functional runtime control (`pinned` vs `unpinned`):** modeled
  after Eelco Dolstra's
  [*The Purely Functional Software Deployment Model* (2006)](https://edolstra.github.io/pubs/phd-thesis.pdf),
  packages are expected to keep their executable code pinned and immutable
  at runtime—not only during build/install. Self-updates, automatic update
  checks, dynamic code downloads, and mutable overwrites (such as
  `targets.darwin.copyApps` on macOS) are turned off whenever upstream allows
  it.
- **No local compilation when avoidable:** upstream flakes that do not
  compile, signed prebuilt releases, and published artifacts (such as npm)
  are preferred over building from source locally.
- **Telemetry off by default:** telemetry and error reporting are not part of
  the `pinned`/`unpinned` gate, but are turned off by default as a privacy
  preference where a switch exists, with user configuration taking
  precedence.
- **Single-source pin & verification:** upstream checksums, GitHub asset
  digests, npm security overrides, and Apple Developer ID signatures are
  verified without requiring macOS to audit them.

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
