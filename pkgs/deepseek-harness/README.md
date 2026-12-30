# deepseek-harness

[DeepSeek Harness](https://github.com/deepseek-ai/deepseek-harness), the
upstream `dsh` CLI. The package includes the browser UI shipped with the CLI.

**Systems:** `aarch64-darwin`, `x86_64-linux`, `aarch64-linux`.

**How it's installed:** assembled from upstream's published npm packages,
with dependencies lifted past their advisories (see Security overrides);
nothing compiles.

## Usage

Home Manager installs the package for one user with the pkgsnix overlay.

```nix
home.packages = [ pkgs.xn4n.deepseek-harness ];
```

NixOS and nix-darwin can install the package system-wide.

```nix
environment.systemPackages = [ pkgs.xn4n.deepseek-harness ];
```

Run `dsh web` to start the local UI.

## Security overrides

`security-overrides.json` lifts dependencies with a published advisory to
their first patched release, through npm `overrides` in
`install-lock/package.json`, where upstream's exact pins still name a
vulnerable one (`fflate`, `@modelcontextprotocol/client`,
`@modelcontextprotocol/server`). Each
stays within the major version upstream asks for, and nothing else in the
lock changes. `update.sh` resolves every release without them first and
drops each override that upstream's pins already meet.

`tar` 7 has open advisories that only version 8 fixes, a major version that
upstream does not ask for yet, so it stays until upstream moves. The Harness
uses it (`dsh-upstream-skills`) only to list the entries of the skill
archives it downloads from GitHub, never to extract one to disk, which most
of those advisories need; a crafted archive could still stall or crash it.

## Updates and telemetry

Nix updates the CLI from the official npm `latest` channel, which can point
to a preview release. The package defaults feedback uploads and product
analytics to `DISABLED`. Set `DSH_TELEMETRY_MODE=FEEDBACK,PRODUCT` in the
environment or Harness `.env` file to restore upstream's default, or set
`FEEDBACK` or `PRODUCT` to enable only that channel (the earlier
`FEEDBACK_ONLY` value remains accepted).

## Maintenance

`update.sh` refreshes the npm lockfile, applies `security-overrides.json`
and verifies the CLI dependency's integrity against the npm registry. On
each bump, check `dsh --version`, that `dsh web --help` loads with the
pinned Node.js runtime, and that the launcher disables both telemetry
channels by default while respecting explicit opt-ins. A new advisory
against a dependency gets an entry in `security-overrides.json` (`"<package>": "^<first patched version>"`)
when its patched release keeps the major version.
