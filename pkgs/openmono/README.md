# openmono

[OpenMono](https://openmono.com/) is a monospace font for code, licensed under
the SIL Open Font License 1.1. This package installs the standard family's
TrueType faces.

The optional Nerd variant adds Nerd Fonts glyphs and ships four TrueType faces.

**Systems:** `aarch64-darwin`, `x86_64-linux`, `aarch64-linux`.

**How it's installed:** upstream's prebuilt release; nothing compiles.

## Usage

With the overlay enabled in NixOS or nix-darwin, add the font to the system
configuration.

```nix
fonts.packages = [ pkgs.xn4n.openmono ];
```

To install the Nerd variant, use the override in the font list.

```nix
fonts.packages = [ (pkgs.xn4n.openmono.override { nerd = true; }) ];
```

Configurations that used `pkgs.xn4n.openmononerd` can use this override.

For a user-level installation through Home Manager on Linux, add
`pkgs.xn4n.openmono` to `home.packages` and set
`fonts.fontconfig.enable = true;`.

## Updates and telemetry

The package contains static font files and the upstream license. Updates come
through the flake.

## Maintenance

The update workflow tracks the standard and Nerd OpenMono release archives. The install
check scans the installed TrueType faces and verifies the regular family name.
