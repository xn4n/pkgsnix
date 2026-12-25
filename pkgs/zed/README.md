# zed

[Zed](https://zed.dev/), from the official stable prebuilt releases. Systems:
`aarch64-darwin`, `x86_64-linux` and `aarch64-linux`. No Zed source compilation
or CPU emulation.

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

**How it's installed:** upstream's prebuilt release, with the macOS app left
unchanged so its signature holds; nothing compiles.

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
and explains that updates come through Nix. On macOS, `Zed.app` opened from
Finder or the Dock bypasses the launcher environment. For that case the Home
Manager module's `auto_update = false` turns off automatic checks, and its
launchd agent sets `ZED_UPDATE_EXPLANATION` in the user's launchd environment
at login and activation, so the app's **Check for Updates** menu item explains
that updates come through Nix instead of installing one. A Zed that was
already open sees it after a restart. `auto_update = true` in `userSettings`
leaves that agent out.

Without the module, `Zed.app` opened that way checks for updates. The store
bundle and nix-darwin's root-owned copy in `/Applications/Nix Apps` are
read-only, but the updater can replace Home Manager's writable copy in
`~/Applications/Home Manager Apps` (`targets.darwin.copyApps`). To
turn both off by hand, set `auto_update` to `false` in Zed's settings file and
`ZED_UPDATE_EXPLANATION` to any text in launchd's user environment
(nix-darwin's `launchd.user.envVariables`).

What Zed downloads while it runs: the latest release of the extensions in
`auto_install_extensions` (`html` by default), updates of installed
extensions, and the language server of a supported language when none is found
on `PATH`
([`default.json`](https://github.com/zed-industries/zed/blob/v1.33.0/assets/settings/default.json)).
They go to Zed's data directory and never replace the app.

`update.sh` follows GitHub's latest stable release and checks all three
asset downloads against their GitHub SHA-256 digests. New versions go
through update PRs and CI, then are selected with `nix flake update xn4n`
and a configuration rebuild. Updates never replace the app's signed files
in place.

## Maintenance

CI runs the CLI version check on every system. macOS additionally checks
the bundle version, executable, native ARM64 Mach-O slice and the app's code
signature with `codesign --verify --deep --strict`. Linux checks
the editor's `--help` path to load its libraries and verifies its ELF CPU
architecture. These headless checks do not test rendering or GPU drivers.

On every bump, recheck the release asset names, bundled `bin/zed` and
`libexec/zed-editor` layout, settings keys and `ZED_UPDATE_EXPLANATION` in
upstream's `crates/auto_update/src/auto_update.rs`. The macOS app bundle must
remain untouched to preserve its official code signature.
