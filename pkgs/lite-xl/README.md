# lite-xl

[Lite XL](https://lite-xl.com/) from upstream's "addons" release, as a real
`Lite XL.app` (`$out/Applications`) plus a `bin/lite-xl` launcher. Compared with
nixpkgs' `lite-xl` (base release, no bundle) it adds ~100 language plugins
(Nix, Go, Rust, TOML, YAML, shell, ...), ~50 colour schemes and the `widget`
library. Core and plugins come from one release, so they always match.

Apple Silicon only (the upstream arm64 dmg). The bundle is ad-hoc signed
upstream and left untouched (`dontFixup`). Home Manager and nix-darwin link
`Applications/*.app` into the usual app folders.

User config (`init.lua`, extra plugins, colours) still goes in
`~/.config/lite-xl/`. `update.sh` bumps to the latest upstream release.

**How it's installed:** upstream's prebuilt release, with the macOS app left
unchanged so its signature holds; nothing compiles.

## Not fully Nix-controlled

- **What escapes:** not yet audited. This README does not say whether
  Lite XL has an update check, an updater or telemetry, and the package sets
  nothing to turn any of them off.
- **Why:** the package installs upstream's unmodified release; its binary
  and settings have not been inspected for those behaviors.
- **What the package does:** the pinned release is the only one Nix
  installs.
- **What would close it:** inspect the app's binary, docs and settings
  schema, record the result in `## Updates and telemetry`, then remove this
  section or replace it with the gap found.

## Usage

```nix
home.packages = [ pkgs.xn4n.lite-xl ];
```
