# google-chrome

Google Chrome's latest Stable release for macOS, from Google's signed,
notarized universal dmg, installed untouched as `$out/Applications/Google
Chrome.app` with a `bin/google-chrome` wrapper. Nothing is compiled.

On macOS, `google-chrome` runs the app's copy in Home Manager's, then
nix-darwin's app folder when its executable, `Info.plist` and code-signature
seal match the package's, and falls back to the store bundle.

**Systems:** `aarch64-darwin`. On Linux use nixpkgs' `google-chrome`.

**License:** unfree. This flake's own `packages` allow it; through the
overlay, the consuming nixpkgs config has to allow `google-chrome`.

**How it's installed:** upstream's prebuilt release, with the macOS app left
unchanged so its signature holds; nothing compiles.

## Not fully Nix-controlled

Applies to macOS, the only supported platform.

- **What escapes:** Google's updater (GoogleUpdater) can be installed under
  `~/Library` on first launch, and Chrome's **Set Up Automatic Updates for All
  Users** installs a system-wide updater that runs as root and could replace
  the app copy.
- **Why:** GoogleUpdater reads its policy (`UpdateDefault`) only from managed
  preferences, and only on a Mac enrolled in MDM. The signed bundle cannot be
  patched.
- **What the package does:** the store and nix-darwin copies cannot be
  replaced. Home Manager's copy needs the read-only-apps module. Nothing
  stops the updater from reaching the network.
- **What would close it:** a policy source for the updater that does not need an MDM-enrolled Mac.
  Recheck on each bump.

## Usage

```nix
home.packages = [ pkgs.xn4n.google-chrome ];
```

## Updates and telemetry

Chrome's updater, Google's GoogleUpdater, can't replace the copy in the
read-only Nix store or nix-darwin's root-owned copy in `/Applications/Nix Apps`,
so updates come from this flake (`nix flake update xn4n`). Chrome may still
install Google's updater under `~/Library` on first launch and show an update
notice. Home Manager's writable copy in `~/Applications/Home Manager Apps`
(`targets.darwin.copyApps`) is within that updater's reach unless
`homeManagerModules.read-only-apps` keeps it read-only (see the
[modules README](../../modules/README.md#read-only-apps)), and nothing in the package turns the updater off: GoogleUpdater reads its `updatePolicies`
(`UpdateDefault`) only from managed preferences, and only on a Mac enrolled in
MDM (`profiles status -type enrollment`). Chrome's **Set Up Automatic Updates
for All Users** installs a system-wide updater that runs as root and could
replace either copy.

## Maintenance

`update.sh` takes the newest version Google serves to at least half of Stable
users (the versionhistory API) and its download URL from Google's update
server, and never downgrades. It downloads the dmg (~280 MB) to hash it.
