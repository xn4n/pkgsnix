# codex

[OpenAI Codex CLI](https://github.com/openai/codex) from upstream's prebuilt
release, as published to npm (`@openai/codex@<version>-<platform>`, the
package `npm install -g @openai/codex` pulls in). Nothing is compiled, unlike
nixpkgs' and [llm-agents.nix](https://github.com/numtide/llm-agents.nix)'
`codex`, which build it (and V8) from source.

The platform package already holds upstream's whole layout, kept as is in
`libexec/codex`: `bin/codex`, `bin/codex-code-mode-host`, `codex-path/rg`,
`codex-resources/` (bubblewrap on Linux, the voice runtime) and
`codex-package.json`. `bin/codex` is a wrapper that execs it there, since
Codex looks for those files next to its real path. Shell completions for bash, fish and zsh are
generated from the binary.

- macOS: upstream's signed binaries, untouched (`dontFixup`).
- Linux: the binaries are static (musl), except the voice host and its bundled
  GStreamer, which need only glibc: its interpreter is pointed at Nix's
  loader, and its libraries come from its own `$ORIGIN/../lib`.

**Systems:** `aarch64-darwin`, `x86_64-linux`, `aarch64-linux`.

**How it's installed:** upstream's prebuilt release; nothing compiles.

## Usage

`homeManagerModules.codex` extends Home Manager's own `programs.codex`, so
`settings` (`config.toml`), `context` (`AGENTS.md`), skills, MCP servers and
the rest are configured there, declaratively:

```nix
{
  imports = [ inputs.xn4n.homeManagerModules.codex ];

  programs.codex = {
    enable = true; # package defaults to this flake's codex
    settings.model = "gpt-5";
  };
}
```

It also links `app-server-daemon/current` (see below) in the Codex home Home
Manager uses (`~/.codex`, or `$XDG_CONFIG_HOME/codex` with
`home.preferXdgDirectories`), so the daemon's pin is part of the generation
instead of something the wrapper writes at run time.

When the CLI is installed independently and `config.toml` is a writable
file or symlink, the daemon pin can be enabled without enabling Home
Manager's Codex configuration management:

```nix
{
  imports = [ inputs.xn4n.homeManagerModules.codex ];
  home.packages = [ pkgs.xn4n.codex ];
  programs.codex.pinAppServerDaemon = true;
}
```

The selected `programs.codex.package` must match the installed CLI.
Existing real directories at the daemon selection path must be migrated
manually before Home Manager can link it. This option does not restart a
running daemon or manage `config.toml`.

## ChatGPT Desktop

The [ChatGPT desktop package](../chatgpt) can be installed alongside the
CLI on macOS. Its app bundle and launcher are separate; the shared daemon
selection under `CODEX_HOME` is still managed by this CLI package. Codex
updates independently of the desktop. The optional ChatGPT nix-darwin
policy disables both upstream desktop and daemon updates without
changing the user configuration. Desktop updates run a separate coexistence check; Codex updates do not
depend on it. Desktop releases that cannot work with the selected Codex
runtime should be held, not force a Codex downgrade. See the
[coexistence notes](../chatgpt#coexistence-with-codex-cli) for version and
runtime compatibility checks before changing the daemon pin.

## Updates and telemetry

Codex doesn't update itself here (no `CODEX_MANAGED_BY_*` package manager is
set). The Home Manager module defaults `check_for_update_on_startup` and
`analytics.enabled` to `false` in `programs.codex.settings`, disabling startup
update checks and usage analytics. Set either to `true` to enable it again.
These are configuration defaults: the wrapper adds no `-c` overrides, which
would force embedded mode instead of using the shared background server.

Without the Home Manager module, or with only `pinAppServerDaemon` from it, the
prebuilt binary keeps upstream's defaults for update checks and analytics.
Disable them in `$CODEX_HOME/config.toml`
(`~/.codex/config.toml` by default):

```toml
check_for_update_on_startup = false

[analytics]
enabled = false
```

Merge these settings into an existing file, placing the top-level update
setting before any table headers and using an existing `[analytics]` table
if present. Set either value to `true` to enable it again.

`codex app-server daemon` would copy the running package into
`$CODEX_HOME/packages/app-server-daemon/releases` and keep that copy updated
from upstream, unless `current` there already names a package (llm-agents.nix
patches the source instead). So the wrapper points
`$CODEX_HOME/packages/app-server-daemon/current` at this package's
`libexec/codex`, replacing a link to an older one: the daemon then runs from
the store, and its updater stays off, since it only follows a release under
`releases/`. A real directory there is left alone, and so is a link that
already resolves to this package (Home Manager's, with the module above).

Everything else in `~/.codex` (config, login, sessions) stays the user's; the
store holds only the program.

## Maintenance

`update.sh` follows npm's `latest` tag and pins each platform package by the
integrity hash the registry publishes, so nothing is downloaded.
