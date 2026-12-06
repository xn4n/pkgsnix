# telegram

Telegram's official **native macOS client**, not the cross-platform Telegram
Desktop app. The ZIP from `osx.telegram.org` is installed as the untouched
signed `$out/Applications/Telegram.app`, with a `bin/telegram` launcher.
Supports `aarch64-darwin` (Apple Silicon, macOS 11 or later). No compilation.

On macOS, `telegram` runs the app's copy in Home Manager's, then nix-darwin's
app folder when its executable, `Info.plist` and code-signature seal match the
package's, and falls back to the store bundle.

**How it's installed:** upstream's prebuilt release, with the macOS app left
unchanged so its signature holds; nothing compiles.

## Usage

```nix
home.packages = [ pkgs.xn4n.telegram ];
```

## Dictator

Dictator is a separate app, not part of Telegram.app. On Apple Silicon
with macOS 14 or later, Telegram's Dictator screen can download and install
it outside Nix. For a declarative installation, use
[the Dictator package](../dictator) and pair the two apps after launch.

## Updates and telemetry

`update.sh` reads the official stable appcast, compares numeric version/build
pairs from [the stable XML feed](https://osx.telegram.org/updates/versions.xml)
instead of its unreliable publication dates, and pins the ZIP's
SHA-256. A new build of the same version is an update too. Updates pass
through a PR. Upstream publishes a Sparkle DSA signature, not a SHA-256
manifest; this updater pins the HTTPS download but does not verify that
signature. The install check verifies the executable, version and build
number without opening the app or signing in.

The native client has a custom updater, not Sparkle's standard automatic
checking scheduler. Upstream's `Telegram-Mac/updater/AppUpdateViewController.swift`
starts its own periodic checks (`resetUpdater`); setting
`SUEnableAutomaticChecks` would not disable that loop. No supported runtime
switch to disable the loop or the app's analytics was found. This package
keeps the signed bundle intact and does not claim to disable either.

The stable direct build uses `https://osx.telegram.org/updates/versions.xml`
for the HTTP feed. With an account, it can use `macos_stable_updates_xml`
and the referenced file posts over MTProto instead. Blocking the HTTP
hostname alone therefore does not disable the updater.
Its updater cannot replace a bundle in the read-only Nix store or
nix-darwin's root-owned copy in `/Applications/Nix Apps`, but may still check
and download updates. Home Manager's writable copy in
`~/Applications/Home Manager Apps` (`targets.darwin.copyApps`) it can replace,
and nothing in the app turns it off. The nix-darwin copy is out of its reach,
and `homeManagerModules.read-only-apps` keeps Home Manager's copy read-only
(see the [modules README](../../modules/README.md#read-only-apps)). Use
`nix flake update xn4n` to update the installed package; avoid using the
in-app installer.

To let the app's own updater run instead of Nix pinning it, install it with
`homeManagerModules.mutable-apps` (see the
[modules README](../../modules/README.md#mutable-apps)): Nix copies it only when it is absent or
newer than the installed copy.

## Maintenance

On a bump, recheck the appcast enclosure, version/build numbers, native
bundle executable and upstream updater behavior. The upstream source and
license are at https://github.com/TelegramMessenger/telegram-macos.
