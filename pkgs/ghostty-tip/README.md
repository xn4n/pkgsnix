# ghostty-tip

[Ghostty](https://ghostty.org/)'s rolling [`tip`](https://github.com/ghostty-org/ghostty/releases/tag/tip)
build from `main`, built by `pkgs/ghostty/package.nix` (`tip = true`) from
upstream's `Ghostty.dmg` as `$out/Applications/Ghostty.app` plus a
`bin/ghostty` launcher. Nothing is compiled: the derivation unpacks the dmg and
copies the signed, notarized bundle untouched (`dontFixup`).

`version` in `hashes.json` is `<build date>-<short commit>`, bumped daily by
`update.sh`. See [ghostty](../ghostty/README.md) for outputs (`man`,
`shell_integration`, `terminfo`, `vim`), the launcher copy selection and
bundle ID notes.

**Systems:** `aarch64-darwin` (universal binary).

**How it's installed:** upstream's prebuilt release, with the macOS app left
unchanged so its signature holds; nothing compiles.

## Not fully Nix-controlled

Applies to macOS, the only supported platform.

- **What escapes:** the built-in Sparkle updater checks its channel and can
  replace Home Manager's writable copy.
- **Why:** upstream's switch is `auto-update = "off"` in Ghostty's own
  configuration. The package does not write the user's configuration, and this
  flake ships no Ghostty module, so the setting is a manual step.
- **What the package does:** the [read-only-apps module](../../modules/README.md#read-only-apps) keeps Home Manager's copy from being
  replaced. Nothing stops the check itself.
- **What would close it:** a Home Manager module that sets `auto-update` on
  every activation. Recheck on each bump.

## Usage

```nix
home.packages = [ pkgs.xn4n.ghostty-tip ];
```

## Updates and telemetry

The built-in Sparkle updater still checks its channel and can replace Home
Manager's writable copy in `~/Applications/Home Manager Apps` unless
`homeManagerModules.read-only-apps` keeps it read-only (see the
[modules README](../../modules/README.md#read-only-apps)). Turn it off in
Ghostty's config (e.g. `programs.ghostty.settings.auto-update = "off"`).

## Maintenance

- **Tip pins expire.** Every tip build replaces `Ghostty.dmg` at the same URL,
  so a pinned tip hash only downloads until the next build. Stay on the daily
  bump.
- **No upstream checksums.** `update.sh` downloads `Ghostty.dmg` to hash it
  when the tip release asset changes.
