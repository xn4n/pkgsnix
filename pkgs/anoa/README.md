# anoa

[Anoa](https://github.com/porcupine-md/anoa-browser) is a browser CLI with
emulated CDP. This package uses upstream's prebuilt binaries.

- macOS Apple Silicon: the signed universal executable uses WKWebView. Anoa
  2 no longer ships an app bundle.
- Linux x86-64 and ARM64: the executable uses Nix's WebKitGTK 4.1 and GTK 3.
  Xvfb is on the launcher path for headless use without a display.

**Systems:** `aarch64-darwin`, `x86_64-linux`, `aarch64-linux`.

**How it's installed:** upstream's prebuilt release; nothing compiles.

## Usage

```nix
{ environment.systemPackages = [ pkgs.xn4n.anoa ]; }
```

## Updates and telemetry

Updates come from this flake (`nix flake update xn4n`).

## Maintenance

`update.sh` follows upstream's latest GitHub release.

CI checks `anoa --version` and verifies the macOS binary's Developer ID
signature (team `TVFQAT4MZP`).
