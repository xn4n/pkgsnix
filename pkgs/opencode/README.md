# opencode

[OpenCode](https://opencode.ai) 2 from upstream's prebuilt release, as
published to npm (`@opencode/cli-<platform>`, the package
`opencode.ai/v2/install` installs). Nothing is compiled.

`libexec/opencode` is upstream's single Bun-compiled binary. On macOS it is
untouched (`dontFixup`); on Linux it needs only glibc, so its interpreter is
pointed at Nix's loader (stripping is off, since that would cut off the program
Bun appends). `bin/opencode` is a wrapper that keeps it on Nix:

- `OPENCODE_DISABLE_AUTOUPDATE=1`: no update check, and no automatic install
  of a newer release.
- `opencode upgrade` / `opencode update` are refused: they would install a
  second copy into `~/.opencode/bin`. Update the flake input instead.
- ripgrep from Nix is appended to `PATH`, so OpenCode doesn't download its own
  into `~/.cache/opencode/bin`.

The background server (`opencode service`) runs this same store binary; after
an update, `opencode service restart` moves it to the new one. Shell
completions for bash, fish and zsh come from `opencode --completions`.
Config, logins and sessions stay in `~/.config/opencode` and
`~/.local/share/opencode`; what OpenCode fetches from npm at runtime goes to
`~/.cache/opencode`, as upstream does.

Systems: `aarch64-darwin`, `x86_64-linux`, `aarch64-linux`. The x86_64 binary
needs AVX2 (upstream's `-baseline` build is for older CPUs).

**How it's installed:** upstream's prebuilt release; nothing compiles.

## Not fully Nix-controlled

Concerns macOS and Linux.

1. **What escapes Nix:** OpenCode installs code from npm while it runs: the SDK
   of a model provider that isn't built in, on first use; configured plugins;
   and Prettier, oxfmt or Biome for a project that uses one, when OpenCode's
   formatters are on. The program itself doesn't update.
2. **Why:** upstream loads these through its own npm client
   ([`dynamic.ts`](https://github.com/anomalyco/opencode/blob/v2.6.7/packages/core/src/plugin/provider/dynamic.ts),
   [`builtins.ts`](https://github.com/anomalyco/opencode/blob/v2.6.7/packages/core/src/formatter/builtins.ts))
   and no switch for it was found.
3. **What the package does:** the update check, automatic installs and
   `opencode upgrade` are off, and ripgrep comes from Nix instead of a
   download. The store copy cannot be replaced.
4. **What would close the gap:** an upstream switch for runtime npm installs.
   Until then, staying with built-in providers and leaving out npm plugins
   avoids most of them. Recheck on a bump.

## Usage

```nix
home.packages = [ pkgs.xn4n.opencode ];
```

## Updates and telemetry

`OPENCODE_DISABLE_AUTOUPDATE=1`, always set by the wrapper, turns off the
update check and automatic installs; `opencode upgrade` and `opencode update`
are refused. Updates come from this flake.

`update.sh` follows npm's `latest` tag of `@opencode/cli` (the version
`opencode.ai/update/api/latest/cli/npm` reports) and pins each platform
package by the integrity hash the registry publishes, so nothing is
downloaded.
