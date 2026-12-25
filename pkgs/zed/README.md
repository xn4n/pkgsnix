# zed

[Zed](https://zed.dev/), from the official stable prebuilt releases. No Zed
source compilation or CPU emulation.

- macOS: the official Apple Silicon DMG, installed as the unchanged signed
  `$out/Applications/Zed.app`. `bin/zed` invokes the bundle's official CLI,
  from Home Manager's or nix-darwin's copy of `Zed.app` when that copy is
  this build (`lib/app-copy-launcher.sh`), so the CLI opens the copy and the
  store bundle never shows up in Finder's Open With.
  Neither Mach-O executable nor app resources are patched or stripped.
- Linux: the official architecture-specific tarball, with its `zed.app`
  layout and bundled libraries preserved under `$out/libexec/zed`. ELF
  loaders and library paths are adjusted for Nix. The launcher and desktop
  entry use `bin/zed`; Vulkan and window-system libraries come from nixpkgs.

**Systems:** `aarch64-darwin`, `x86_64-linux`, `aarch64-linux`.

**How it's installed:** upstream's prebuilt release, with the macOS app left
unchanged so its signature holds; nothing compiles.

## Not fully Nix-controlled

Concerns macOS only.

1. **What escapes Nix:** in `Zed.app` opened from Finder or the Dock, the
   **Check for Updates** menu item downloads a newer Zed and installs it over
   the running app. It can replace Home Manager's writable copy in
   `~/Applications/Home Manager Apps`, not the store bundle or nix-darwin's
   root-owned copy. Without the Home Manager module, Zed opened that way also
   checks for updates on its own.
2. **Why:** `auto_update = false` stops only the automatic check. The menu item
   is blocked by `ZED_UPDATE_EXPLANATION`
   ([`auto_update.rs`](https://github.com/zed-industries/zed/blob/v1.33.0/crates/auto_update/src/auto_update.rs)),
   which only the launcher sets, and the signed bundle can't carry it.
3. **What the package and module do:** `bin/zed` sets
   `ZED_UPDATE_EXPLANATION`, and the Home Manager module sets
   `auto_update = false`.
4. **What would close the gap:** an upstream setting that also turns off the
   menu item, or `ZED_UPDATE_EXPLANATION` in launchd's user environment.
   Recheck on a bump.

## Usage

```nix
home.packages = [ pkgs.xn4n.zed ];
```

## Updates and telemetry

The Home Manager module extends Home Manager's existing `programs.zed-editor`
options. It selects this flake's package and defaults automatic update
checks, diagnostic submissions and usage metrics to off, for GUI launches
as well as terminal launches:

```nix
imports = [ inputs.xn4n.homeManagerModules.zed ];
programs.zed-editor.enable = true;
```

The defaults are the documented Zed settings `auto_update = false`,
`telemetry.diagnostics = false` and `telemetry.metrics = false`, written to
Zed's `settings.json` through Home Manager. Explicit values in
`programs.zed-editor.userSettings` override them, including `true` to
re-enable checks or telemetry. The module manages that settings file through
Home Manager's normal Zed configuration options; it does not patch the app.

The launcher sets upstream's `ZED_UPDATE_EXPLANATION` package-manager switch.
It prevents updater polling and manual self-update through that launch path,
and explains that updates come through Nix. On macOS, launching `Zed.app`
directly bypasses the launcher environment: the Home Manager settings also
turn off automatic checks for that case, but not the app's **Check for
Updates** menu item. Without the module, the same settings can be set in Zed's
settings file. The store bundle and nix-darwin's root-owned copy in
`/Applications/Nix Apps` are read-only; Home Manager's copy in
`~/Applications/Home Manager Apps` (`targets.darwin.copyApps`) is writable, so
an update from that menu can replace it. Zed reads `ZED_UPDATE_EXPLANATION` at
runtime, so for `Zed.app` opened from Finder or the Dock it can also go into
launchd's user environment (nix-darwin's `launchd.user.envVariables`); its
manual update check then explains that updates come through Nix.

What Zed downloads while it runs: the latest release of the extensions in
`auto_install_extensions` (`html` by default), updates of installed
extensions, and the language server of a supported language when none is found
on `PATH`
([`default.json`](https://github.com/zed-industries/zed/blob/v1.33.0/assets/settings/default.json)).
They go to Zed's data directory and never replace the app.

## Maintenance

`update.sh` follows GitHub's latest stable release and checks all three
asset downloads against their GitHub SHA-256 digests. New versions go
through update PRs and CI, then are selected with `nix flake update xn4n`
and a configuration rebuild. Updates never replace the app's signed files
in place.

CI runs the CLI version check on every system. macOS additionally checks
the bundle version, executable, native ARM64 Mach-O slice and the app's code
signature with `codesign --verify --deep --strict`. Linux checks
the editor's `--help` path to load its libraries and verifies its ELF CPU
architecture. These headless checks do not test rendering or GPU drivers.

On every bump, recheck the release asset names, bundled `bin/zed` and
`libexec/zed-editor` layout, settings keys and `ZED_UPDATE_EXPLANATION` in
upstream's `crates/auto_update/src/auto_update.rs`. The macOS app bundle must
remain untouched to preserve its official code signature.
