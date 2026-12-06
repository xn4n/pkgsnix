# Tinycast

[Tinycast](https://tinycast.dev/) is a native launcher with hotkeys, clipboard
history and window management. The package installs upstream's signed app for
Apple Silicon on macOS 26 or later, under the AGPL-3.0-or-later license.

**How it's installed:** upstream's prebuilt release, with the macOS app left
unchanged so its signature holds; nothing compiles.

## Usage

With the overlay enabled in nix-darwin:

```nix
environment.systemPackages = [ pkgs.xn4n.tinycast ];
```

The package exposes `Tinycast.app` in `Applications` and a `tinycast` launcher.
For a user-level installation with managed update behavior, import
`xn4n.homeManagerModules.tinycast` and set `programs.tinycast.enable = true;`.

## Updates and telemetry

The Home Manager module turns off automatic update checks on each activation
by setting Tinycast's `automaticallyCheckForUpdates` preference to false.
Relaunch Tinycast to load the preference after activation. Set
`programs.tinycast.checkUpdates = true` to let the app manage that preference
again and enable **Automatically check for updates** in **Settings → General**.
For a package-only installation, turn the same setting off in the app.
Tinycast can also import that preference from its optional settings file and
iCloud Sync. Keep `general.automaticallyCheckForUpdates` false in an imported
settings file and turn off automatic checks on Macs that sync the preference.

Manual checks remain available. Tinycast requires a writable bundle and parent
directory to install a self-update. The Nix store is read-only, and the module
keeps Tinycast's Home Manager `copyApps` bundle read-only between activations.
A writable app copy without the module can self-update. Flake updates come
through Nix. Tinycast upstream documents no telemetry.

To let the app's own updater run instead of Nix pinning it, install it with
`homeManagerModules.mutable-apps` (see the
[modules README](../../modules/README.md#mutable-apps)): Nix copies it only when it is absent or
newer than the installed copy. Leave `programs.tinycast.enable` off for it, and turn on **Automatically check for updates** in Tinycast.

## Maintenance

Each bump verifies the stable release archive against GitHub's asset digest.
CI checks the version, Apple Silicon slice and Developer ID signature of the
bundle. On a bump, verify the preference key and the updater's write checks
against the tagged upstream source.
