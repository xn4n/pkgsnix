# DeepSeek Harness

Packages the upstream `dsh` CLI for Apple Silicon macOS and x86_64 and
AArch64 Linux. The package includes the browser UI shipped with the CLI.

## Usage

Home Manager installs the package for one user with the pkgsnix overlay.

```nix
home.packages = [ pkgs.xr3t.deepseek-harness ];
```

NixOS and nix-darwin can install the package system-wide.

```nix
environment.systemPackages = [ pkgs.xr3t.deepseek-harness ];
```

Run `dsh web` to start the local UI.

## Updates and telemetry

Nix updates the CLI from the official npm `latest` channel, which can point
to a preview release. The package defaults session telemetry to `DISABLED`.
Set `DSH_TELEMETRY_MODE=FEEDBACK_ONLY` in the environment or Harness
`.env` file to restore upstream’s default.

## Maintenance

`update.sh` refreshes the npm lockfile and verifies the CLI dependency's
integrity against the npm registry. On each bump, check `dsh --version`
and that `dsh web --help` loads with the pinned Node.js runtime.
