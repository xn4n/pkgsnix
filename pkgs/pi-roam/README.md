# Pi Roam

[Pi Roam](https://pi.dev/download) server and CLI (`pi-roam`), assembled from
the upstream stable channel release archives:

- `pi-roam` (JavaScript server bundle and plugins)
- `node` (Node.js 26 and `esbuild`, as required by upstream's `engines.node >= 26.15.1`)
- `pi-env` (the machine agent daemon binary)

The layout under `$out/lib/pi-roam` mirrors the upstream installer layout so
`bin/pi-roam` resolves its bundled `node/bin/node`, `node/bin/esbuild`, and
`pi-env/pi-env-<platform>-<arch>/pi-env` without running the upstream shell
installer. On Linux, `node` is patched with `patchelf` setting `rpath` before
the interpreter (for huge-page alignment).

**How it's installed:** prebuilt upstream archives pinned by SRI SHA-256 hash;
nothing compiles.

## Not fully Nix-controlled

This package applies to both macOS (`aarch64-darwin`) and Linux
(`aarch64-linux`, `x86_64-linux`):

1. **What has not been audited:** runtime update checks, telemetry, and live
   model catalog or plugin fetches inside the `pi-roam` server bundle and
   `pi-env` daemon have not yet been audited end-to-end.
2. **Why:** `apps/roam/src/bin.ts` contains no self-update command for the
   server itself, and exposes `PI_ROAM_MODEL_CATALOG` for live model catalog
   fetching, plus `pi-roam plugin install` / `plugin update` for user-added
   plugins. The full bundle and `pi-env` binary still need runtime and string
   auditing for any background update check or telemetry request.
3. **What the package does today:** pins `pi-roam`, `node`, and `pi-env` in the
   Nix store without the upstream `install.sh` updater.
4. **What would close the gap:** audit the unpacked `pi-roam` bundle and
   `pi-env` binary for outbound update checks or telemetry, set upstream's
   disable switches (such as `PI_ROAM_MODEL_CATALOG` or telemetry env vars if
   present) in a wrapper around `bin/pi-roam`, and recheck on each bump.

## Usage

```sh
nix run github:xn4n/pkgsnix#pi-roam -- --help
nix build github:xn4n/pkgsnix#pi-roam
```

Home Manager or nix-darwin, with `xn4n` passed as an input:

```nix
home.packages = [ pkgs.xn4n.pi-roam ];
```

Supported platforms: Apple Silicon macOS (`aarch64-darwin`), Linux ARM64
(`aarch64-linux`), and Linux x86_64 (`x86_64-linux`). The macOS desktop app
(`apps/roam-mac`) is separate and not packaged here.

## Updates and telemetry

No update check or telemetry switch is set yet (see "Not fully Nix-controlled").

## Maintenance

```sh
pkgs/pi-roam/update.sh
nix build --dry-run .#pi-roam
nix build .#pi-roam
```

`update.sh` reads `https://dl.earendil.com/pi-roam/stable/manifest.json`
(format 2), prefetches each archive through `scripts/update-lib.sh`, checks
its SHA-256 against the manifest, and rewrites `hashes.json`.

## Sources

- https://pi.dev/download
- https://pi.dev/roam/install.sh
- https://dl.earendil.com/pi-roam/stable/manifest.json
- https://github.com/earendil-works/pi/tree/stable/apps/roam
