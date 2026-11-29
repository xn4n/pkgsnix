# Antigravity CLI

Packages Google's native `agy` binaries for Apple Silicon macOS and x86_64
and AArch64 Linux. The package is unfree.

## Usage

For a per-user installation with Home Manager and the pkgsnix overlay:

```nix
home.packages = [ pkgs.xr3t.antigravity-cli ];
```

For a system-wide installation on NixOS or nix-darwin:

```nix
environment.systemPackages = [ pkgs.xr3t.antigravity-cli ];
```

Allow `antigravity-cli` in the `allowUnfreePredicate` of the nixpkgs
instance that provides `pkgs`. With `home-manager.useGlobalPkgs = true`,
set `nixpkgs.config.allowUnfreePredicate` in the system configuration.

Run `agy` to start the interactive CLI.

## Updates and telemetry

Nix manages CLI updates. The launcher sets `AGY_CLI_DISABLE_AUTO_UPDATE=true`
and blocks the CLI's `install` and `update` commands. Google account telemetry
preferences apply as in the upstream CLI.

## Maintenance

`update.sh` follows the manifests used by Google's installer and verifies
each archive against its published SHA-512. Check the archive layout,
`agy --version` and the updater opt-out on each bump.
