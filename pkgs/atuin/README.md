# atuin

[Atuin](https://atuin.sh/) records and searches shell history and tracks
supported coding agent sessions. The package installs the official
MIT-licensed CLI.

**Systems:** `aarch64-darwin`, `x86_64-linux`, `aarch64-linux`.

**How it's installed:** upstream's prebuilt release; nothing compiles.

## Usage

Home Manager's built-in Atuin module configures the shell integration. With
the overlay enabled:

```nix
programs.atuin = {
  enable = true;
  package = pkgs.xn4n.atuin;
};
```

The same package can be installed on its own in `home.packages` or
`environment.systemPackages`.

## Updates and telemetry

Updates come from the flake. The wrapper sets `ATUIN_UPDATE_CHECK=false`,
which overrides the automatic update preference in Atuin's config file.
Use `pkgs.xn4n.atuin.override { checkUpdates = true; }` to let Atuin's
`update_check` preference control the version check. The official
`atuin update` command requires a standalone installer receipt for the
running binary, which this package does not create.

Atuin's OpenTelemetry tracing requires an explicit `ATUIN_OTEL` endpoint.
History sync is separate and requires setup.

## Maintenance

On a bump, verify the release manifest and GitHub asset digests. CI runs
the packaged binary and checks that it generates valid Bash initialization.
