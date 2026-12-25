# telegram

[Telegram Desktop](https://desktop.telegram.org/), the official Qt client, not
Telegram for macOS (Swift). The package keeps the `Telegram.app` bundle and
`telegram` launcher names. Switching clients may require signing in again; the
clients do not share local data.

**Systems:** `aarch64-darwin`.

**How it's installed:** the signed app from the official GitHub release DMG,
with no compilation or bundle modification.

## Not fully Nix-controlled

Applies to macOS, the only supported platform.

- **What escapes:** Telegram Desktop's own updater checks for and installs new
  versions, and nothing in the package or a module turns it off.
- **Why:** upstream has no documented switch for redistributions. The only
  control is **Update automatically** in the app's advanced settings, which is
  a manual step stored in the app's own data. The app also learns of updates
  through Telegram's own MTProto connection, the same traffic as messaging, so
  no firewall rule can cut it off without cutting the app off. The signed
  bundle cannot be patched without breaking its signature.
- **What the package does:** the [read-only-apps module](../../modules/README.md#read-only-apps) keeps Home Manager's copy from being
  replaced by an updater running as the user. The store copy and nix-darwin's
  root-owned copy cannot be replaced.
- **What would close it:** an upstream switch (setting, environment variable
  or managed preference) for updates. Recheck on each bump.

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
