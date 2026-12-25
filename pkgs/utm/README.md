# utm

[UTM](https://mac.getutm.app/) from upstream's release `UTM.dmg`, as
`$out/Applications/UTM.app` plus `bin/UTM` and `bin/utmctl` launchers. Nothing
is compiled: the derivation only unpacks the dmg and copies the signed,
notarized bundle, left untouched (`dontFixup`). Unlike nixpkgs' `utm`, which
lags upstream, `update.sh` bumps it to the latest upstream (non-pre-)release.
Upstream re-releases a version as `vX.Y.Z-N` (`v5.0.9-2`); such a release is
pinned as its version, and the install check compares the app's own version
(`appVersion`, `5.0.9`).

Home Manager and nix-darwin link `Applications/*.app` into the usual app
folders.

On macOS, `UTM` and `utmctl` run the app's copy in Home Manager's, then
nix-darwin's app folder when its executable, `Info.plist` and code-signature
seal match the package's, and fall back to the store bundle.

**Systems:** `aarch64-darwin` (universal binary), macOS 12 or later.

**How it's installed:** upstream's prebuilt release, with the macOS app left
unchanged so its signature holds; nothing compiles.

## Usage

```nix
home.packages = [ pkgs.xn4n.utm ];
```

## Updates and telemetry

Updates come from this flake (`nix flake update xn4n`). The v5.0.9-2 bundle
has no updater: it ships no Sparkle framework, no feed URL in `Info.plist` and
no update helper, and its binary has no analytics or crash-report client. It
makes network requests only on user action: the documentation links, the guest
tools download (`getutm.app`) and the GitHub release lookup behind it.

## Maintenance

Recheck the bundle's `Frameworks/` and `Info.plist` on a bump.
