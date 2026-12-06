# rex-app

[Rex for Mac](https://www.superlogical.com/rex/download), the GUI terminal
and multiplexer with its embedded Rex Server, as
`$out/Applications/Rex.app`. This package is unfree and targets Apple
Silicon running macOS 15 or later. Upstream also ships an Intel app, but
this flake does not export Intel macOS packages. The separate
[`rex`](..) package provides the CLI, terminfo and service modules
without the GUI. This package does not add another `rex` to PATH.

**How it's installed:** upstream's stable disk image, with the signed app
bundle copied unchanged; nothing compiles.

## Usage

```nix
{ environment.systemPackages = [ pkgs.xn4n.rex-app ]; }
```

nix-darwin makes Rex available in its Applications folder. The app starts
its embedded server; no additional service module is needed. The package can
also be installed through Home Manager with `home.packages` or with the
Rex Home Manager module:

```nix
{
  imports = [ inputs.xn4n.homeManagerModules.rex ];
  rex.enable = true;
}
```

No separate CLI or server service is installed by this option. The local
server reads the account's existing `~/.config/rex/init.lua` (or the XDG
config location).

## Updates and telemetry

Update the flake pin and rebuild instead of selecting Install Update in
Rex. The signed app checks for updates at launch and then daily; upstream
does not provide a switch to disable checks. For writable installations
such as Home Manager's app copies, turn off automatic download and install
in Settings > General > App Version > Update Channel (info button).
The package leaves those app preferences unchanged. Upstream documents
[no usage telemetry](https://www.superlogical.com/rex/docs/reference/privacy).

To let the app's own updater run instead of Nix pinning it, install it with
`homeManagerModules.mutable-apps` (see the
[modules README](../../../modules/README.md#mutable-apps)): Nix copies it only when it is absent or
newer than the installed copy.

## Maintenance

`update.sh` pins the stable Apple Silicon appcast release, including its
build number and versioned disk image. The macOS install check verifies
the bundle version, build, native arm64 executable, bundled server and
Superlogical Developer ID signature; Linux does not unpack or verify the disk
image.
