# Modules

Modules that belong to no one package. Each package's own modules live in
`pkgs/<name>/` and are described in that package's README.

## default

`darwinModules.default` and `nixosModules.default` (`overlay.nix`) add the
overlay, so packages are `pkgs.xn4n.<name>`, and allow every unfree package
of this flake:

```nix
imports = [ xn4n.darwinModules.default ];
```

It sets `nixpkgs.overlays` and `nixpkgs.config.allowUnfreePackages`
(`xn4n.lib.unfreePackages`). Both merge with the configuration's own
definitions: its overlays and unfree packages stay, and an
`allowUnfreePredicate` still applies to the packages outside the list.
Where the configuration sets `nixpkgs.pkgs`, the overlay still applies but
`nixpkgs.config` is ignored: that `pkgs` has to allow the unfree packages
itself.

Home Manager has no `default`: with `home-manager.useGlobalPkgs`, which
uses the system's nixpkgs (and so its overlay), Home Manager refuses
`nixpkgs` settings. Standalone Home Manager sets both in the `pkgs` it is
given (see the top-level README).

## read-only-apps

`homeManagerModules.read-only-apps` keeps Home Manager's copies of macOS apps
out of reach of the apps' own updaters.

On macOS an app's updater replaces its bundle in place, so where the bundle
lives decides whether it can. The Nix store is read-only, and nix-darwin
copies the apps in `environment.systemPackages` into `/Applications/Nix Apps`
as read-only directories owned by root. Home Manager copies the apps in
`home.packages` into `~/Applications/Home Manager Apps`
(`targets.darwin.copyApps`, on by default from `home.stateVersion` 25.11) as
writable directories owned by the user: an updater can replace such a copy,
and the next activation copies the pinned version back.

The module keeps those copies read-only, for every app Home Manager copies,
from this flake or not:

```nix
imports = [ xn4n.homeManagerModules.read-only-apps ];
targets.darwin.copyApps.readOnly = true;
```

Each activation makes `~/Applications/Home Manager Apps` and everything in it
writable before Home Manager's App Management check and copy, which write
into the bundles, and read-only (`chmod -R a-w`) after the copy. An updater
running as the user then can't replace a copy, write into it or stage a new
one beside it without first changing its permissions back. Sparkle and
Google's updater may ask for an administrator's password instead; given it,
they can replace the copy as root. The unlock also runs while the option is
false, so turning it off leaves no copy that Home Manager can't replace.
With the module dropped from the imports, nothing unlocks the folder, so make
it writable before switching:

```sh
chmod -R u+w ~/Applications/Home\ Manager\ Apps
```

The `whatsapp` module keeps only its own copy read-only the same way. App
updaters can also be cut off the network with the Little Snitch rule group in
[firewall/](../firewall/README.md).

## mutable-apps

`homeManagerModules.mutable-apps` installs macOS apps as writable copies that
the apps' own updaters (Sparkle, Squirrel and the like) keep current, as
Homebrew casks with `auto_updates` do. It is opt-in and the opposite of
`read-only-apps`: Nix installs an app, and from then on the app's updater
owns it.

```nix
imports = [ xn4n.homeManagerModules.mutable-apps ];
targets.darwin.mutableApps = {
  enable = true;
  packages = [ pkgs.xn4n.ghostty pkgs.xn4n.telegram ];
  # directory = "/Applications";  # the default
};
```

On every activation, each `Applications/*.app` of the listed packages is
copied from the store into `directory` (default `/Applications`, which the
administrators can write) when no copy is there yet, or when the pinned
version is newer than the installed one (`CFBundleShortVersionString`, then
`CFBundleVersion`). An installed copy that is equal or newer, because the
app updated itself, is left as it is. A copy is not replaced while the app is
running; the next activation retries. The copy is writable by the user, so the
updater needs no administrator's password, and the Developer ID signature
stays intact.

- Leave a listed package out of `home.packages` and
  `environment.systemPackages`: those install pinned copies into
  `~/Applications/Home Manager Apps` and `/Applications/Nix Apps`, and the
  module asserts against `home.packages`. A package's own module that installs
  it (`programs.<name>.enable`) does the same; where its `package` can be
  `null` (`programs.kiri.package = null`) use that, otherwise skip the
  module's install and set its settings by hand.
- The flake input then stays a floor: bumping it updates an app only when it
  is newer than the installed one, and removing a package from the list
  leaves its copy in place. A downgrade of the pin never replaces a newer
  copy.
- The updater's own switch is not touched. Packages whose module turns it
  off (`helium`, `tinycast`, `zed`, `kiri`) need that module's `checkUpdates`
  or the app's own setting turned on for the updater to run.
- Apps whose updater is a separate root service (Google Chrome, Google Drive,
  Microsoft Office, Santa) or a CLI (`claude-code`, `codex`, `opencode`) are
  not covered; see each README.

| App | Updater | Works with `mutableApps` |
|---|---|---|
| `chatgpt`, `ghostty`, `ghostty-tip`, `helium`, `telegram`, `whatsapp`, `rex-app`, `tinycast` | Sparkle or the app's own (Telegram) | yes |
| `claude-desktop` | Squirrel.Mac | yes |
| `kiri` | its own, swaps the bundle by renaming | yes |
| `firefox`, `zed` | Mozilla's / Zed's | yes (their modules turn it off by default) |
| `google-chrome` | GoogleUpdater | the copy updates, but Chrome's updater installs outside it |
| `google-drive`, `microsoft-*` | Google's / Microsoft AutoUpdate, installed separately | no, left to Nix |
| `utm`, `lite-xl`, `santa`, `dictator`, `muxin` | none of their own | no point; `dictator` updates through Telegram |
