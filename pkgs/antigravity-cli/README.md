# Antigravity CLI

Packages Google's native `agy` binaries for Apple Silicon macOS and x86_64
and AArch64 Linux. The package is unfree.

**How it's installed:** upstream's prebuilt release; nothing compiles.

## Usage

Home Manager installs the package for one user with the pkgsnix overlay.

```nix
home.packages = [ pkgs.xn4n.antigravity-cli ];
```

NixOS and nix-darwin can install the package system-wide.

```nix
environment.systemPackages = [ pkgs.xn4n.antigravity-cli ];
```

Allow `antigravity-cli` in the `allowUnfreePredicate` of the nixpkgs
instance that provides `pkgs`. With `home-manager.useGlobalPkgs = true`,
set the overlay and `nixpkgs.config.allowUnfreePredicate` in the system
configuration.

Run `agy` to start the interactive CLI.

## Updates and telemetry

Nix manages CLI updates. The launcher sets `AGY_CLI_DISABLE_AUTO_UPDATE=true`
and blocks the CLI's `install` and `update` commands. Google account telemetry
preferences apply as in the upstream CLI.

## Maintenance

`update.sh` follows the manifests used by Google's installer and verifies
each archive against its published SHA-512. Check the archive layout,
`agy --version` and the updater opt-out on each bump.
