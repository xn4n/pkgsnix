# google-drive

Google Drive for desktop for macOS, from Google's signed, notarized universal
installer, with a nix-darwin module that installs it into `/Applications` as
Google's installer does. Nothing is compiled.

The dmg is APFS, which `undmg` can't read: 7-Zip takes the APFS partition
out of it and `apfs-cat.py` (with `dissect.apfs`) the installer package out of
the partition. The installer holds four components:

- Google Drive for Apple Silicon: installed, untouched, as
  `$out/Applications/Google Drive.app`;
- Google Drive for Intel: left out;
- Google's updater (GoogleUpdater, Keystone): left out, updates come from
  Nix;
- shortcuts to the Docs, Sheets and Slides web apps (scripts that open them
  in a browser): left out.

**Systems:** `aarch64-darwin`, macOS 13 or later. Google ships no Linux build,
so Linux is unsupported.

**License:** unfree. This flake's own `packages` allow it; through the
overlay, the consuming nixpkgs config has to allow `google-drive`.

**How it's installed:** upstream's prebuilt release, with the macOS app left
unchanged so its signature holds; nothing compiles.

## Not fully Nix-controlled

Applies to macOS, the only supported platform.

- **What escapes:** if Google's updater is on the machine (from an earlier
  install or another Google app), it may hold a registration for Google Drive
  and replace the app.
- **Why:** Google documents no Drive setting that turns updates off, and
  GoogleUpdater's policy needs an MDM-enrolled Mac.
- **What the package does:** the package and module leave the updater out and
  do not register Drive with it; an existing registration is removed with the
  documented `ksadmin` command, and a copy the updater replaces anyway is
  restored at the next activation.
- **What would close it:** an upstream switch, or a module that removes the
  registration itself on activation. Recheck on each bump.

## Usage

```nix
{
  imports = [ inputs.xn4n.darwinModules.google-drive ];
  programs.google-drive.enable = true;
}
```

Google's installer puts the app in `/Applications/Google Drive.app` and its
postinstall script makes `Contents/MacOS/mount_helper` setuid root, which
the Nix store can't hold. So the module doesn't add the package to
`environment.systemPackages`; its activation script copies the app there as
a real directory owned by `root:wheel`, sets that bit and, as the
postinstall script does, refreshes Quick Look (`qlmanage -r`) and asks a
running Google Drive to restart (`SIGUSR1`). It copies the app again when
the package changes, or when the installed copy is no longer the one it put
there (its seal's sha256 is recorded in `/var/db/xn4n-google-drive`), such as
after Google's updater or installer replaced it. A copy already there from
Google's installer is replaced too.

With the module imported and `enable = false`, activation removes the app
again, but only if it is still the copy this module installed. Removing the
module's import altogether leaves the app in place; remove it by hand with
`sudo rm -rf "/Applications/Google Drive.app" /var/db/xn4n-google-drive`.

### Options

| Option | Default | |
|---|---|---|
| `enable` | `false` | Install Google Drive. |
| `package` | this flake's | The Google Drive package. |
| `automaticErrorReporting` | `false` | Error reports to Google (below). |

## Integrity

`update.sh` asks Google's update server (Omaha, as Google's updater does)
for the release it serves a new Apple Silicon install, and checks the
download against the sha256 the server lists. The package checks the
installer's signature by Google's Developer ID Installer certificate (team
`EQHXZ8M8AV`) and every file in it (`verify/pkg-signature-check.py`), and
the
installed app's whole Developer ID seal (`verify/codesign-check.py`) before an update lands. Updates pass through a pull request, as
the module installs a setuid-root helper.

## Migration

When migrating an existing installation from an older repository identity,
move the previous root-owned marker to `/var/db/xn4n-google-drive` before
activation if the new marker does not already exist. Preserve the original
marker contents; they identify the installed copy. Otherwise the module
will reinstall the selected package on activation, and a disabled module
cannot identify a copy recorded only by the previous marker.

## Updates and telemetry

Google Drive updates through Google's updater (Google Software Update,
GoogleUpdater), which its installer installs and registers it with. The
package and module leave the updater out, and don't register Google Drive
with it, so nothing updates the copy in `/Applications`; new releases come
through this flake (`nix flake update xn4n`). Google documents no Drive
setting that turns updates off. If Google's updater is on the machine
anyway (from an earlier install by Google's installer, or another Google
app), it may still hold a registration for Google Drive; remove it with
`sudo "/Library/Google/GoogleSoftwareUpdate/GoogleSoftwareUpdate.bundle/Contents/MacOS/ksadmin" --delete --productid com.google.drivefs`.
A copy it replaces anyway is put back at the next activation. Google says it
may disable Drive releases older than twelve months, so the flake input
needs updating regularly.

Error reports: `automaticErrorReporting = false` (the default) writes
`AutomaticErrorReporting = false` to `/Library/Preferences/com.google.drivefs.settings`,
Google's host-wide settings domain, which a user's own settings
(`~/Library/Preferences/com.google.drivefs.settings`) override, as Google
documents for its settings. The key is one the app reads among its
documented settings, but Google doesn't document it: recheck it on every
bump. `true` writes `true`; `null` writes nothing and leaves a value written
earlier in place (`sudo defaults delete /Library/Preferences/com.google.drivefs.settings AutomaticErrorReporting`
removes it). No other telemetry setting was found.

## Maintenance

On a bump, check that the dmg's APFS volume still holds `GoogleDrive.pkg`,
that its components are still `GoogleDrive_arm64.pkg` (a pbzx payload with
`Google Drive.app` at its root) and the others above, what the components'
`preinstall` and `postinstall` scripts do (the module mirrors them), and
that the app still reads `AutomaticErrorReporting`
(`strings "Google Drive.app/Contents/MacOS/Google Drive"`).
