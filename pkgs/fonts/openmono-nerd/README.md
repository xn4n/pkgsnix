# OpenMono Nerd

[OpenMono](https://openmono.com/) is a monospace font for code, licensed under the
SIL Open Font License 1.1. This package installs the Nerd variant’s TrueType
faces on Linux and Apple Silicon macOS.

## Usage

With the overlay enabled in NixOS or nix-darwin, add the font to the system
configuration.

```nix
fonts.packages = [ pkgs.xr3t.openmono-nerd ];
```

For a user-level installation through Home Manager on Linux, add
`pkgs.xr3t.openmono-nerd` to `home.packages` and set
`fonts.fontconfig.enable = true;`.

## Updates and telemetry

The package contains static font files and the upstream font and glyph licenses. Updates come
through the flake.

## Maintenance

The update workflow tracks the OpenMono Nerd release archive. The install
check scans the installed TrueType faces and verifies the regular family name.
