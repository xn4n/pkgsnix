# Antigravity CLI

Packages Google's native `agy` binaries for Apple Silicon macOS and x86_64
and AArch64 Linux. The package is unfree.

## Usage

```nix
environment.systemPackages = [ pkgs.xr3t.antigravity-cli ];
```

Run `agy` to start the interactive CLI.

## Updates and telemetry

Nix manages CLI updates. The launcher sets `AGY_CLI_DISABLE_AUTO_UPDATE=true`
and blocks the CLI's `install` and `update` commands. Google account telemetry
preferences apply as in the upstream CLI.

## Maintenance

`update.sh` follows the manifests used by Google's installer and verifies
each archive against its published SHA-512. Check the archive layout,
`agy --version` and the updater opt-out on each bump.
