# lite-xl

[Lite XL](https://lite-xl.com/) from upstream's "addons" release, as a real
`Lite XL.app` (`$out/Applications`) plus a `bin/lite-xl` launcher. Compared with
nixpkgs' `lite-xl` (base release, no bundle) it adds ~100 language plugins
(Nix, Go, Rust, TOML, YAML, shell, ...), ~50 colour schemes and the `widget`
library. Core and plugins come from one release, so they always match.

The bundle is ad-hoc signed upstream and left untouched (`dontFixup`). Home
Manager and nix-darwin link `Applications/*.app` into the usual app folders.

User config (`init.lua`, extra plugins, colours) still goes in
`~/.config/lite-xl/`.

**Systems:** `aarch64-darwin` (the upstream arm64 dmg).

**How it's installed:** upstream's prebuilt release, with the macOS app left
unchanged so its signature holds; nothing compiles.

## Usage

```nix
home.packages = [ pkgs.xn4n.lite-xl ];
```

## Updates and telemetry

Updates come from this flake (`nix flake update xn4n`). The v2.1.8 bundle has
no updater and its Lua core and bundled plugins contain no network code,
update check or telemetry; no plugin manager is bundled.

## Maintenance

`update.sh` bumps to the latest upstream release.

Recheck the bundle and the `core/` scripts on a bump.
