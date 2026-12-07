# telegram

[Telegram Desktop](https://desktop.telegram.org/), the official Qt client,
not Telegram for macOS (Swift). Supports Apple Silicon. The package keeps
the `Telegram.app` bundle and `telegram` launcher names. Switching clients
may require signing in again; the clients do not share local data.

**How it's installed:** the signed app from the official GitHub release DMG,
with no compilation or bundle modification.

## Usage

```nix
home.packages = [ pkgs.xn4n.telegram ];
```

## Updates and telemetry

The package does not change the app's preferences or telemetry. Turn off
**Update automatically** in Telegram Desktop's advanced settings to stop
automatic checks and installation. The signed bundle is not patched.
Home Manager's [read-only-apps module](../../modules/README.md#read-only-apps)
protects the installed copy from replacement by an updater running as the
user. Update the flake input and rebuild to receive new versions through Nix.

## Maintenance

`update.sh` follows stable GitHub releases and verifies the asset digest.
Native macOS CI checks the bundle version, Apple Silicon executable and
Telegram's Developer ID signature. Recheck them on a bump.
