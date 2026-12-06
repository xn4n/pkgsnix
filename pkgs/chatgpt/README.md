# chatgpt

OpenAI's official ChatGPT desktop app (Chat, Work and Codex), not ChatGPT
Classic, from the native Apple Silicon release ZIP on
`persistent.oaistatic.com`. Supports `aarch64-darwin`, macOS 14 or later
per OpenAI's system requirements. Unfree: overlay users must allow
`chatgpt` in their nixpkgs configuration. No Linux or Intel Mac package is
exported by this flake.

**How it's installed:** upstream's prebuilt release, with the signed
`ChatGPT.app` unchanged under `$out/Applications` and a `bin/chatgpt`
launcher using the matching installed app copy when present. Nothing compiles.

## Usage

```nix
# nix-darwin
environment.systemPackages = [ pkgs.xr3t.chatgpt ];
# or Home Manager
home.packages = [ pkgs.xr3t.chatgpt ];
```

The bundled app retains upstream's `com.openai.codex` identity.
The launcher is separate from the flake's existing Codex CLI package.

## Coexistence with Codex CLI

`pkgs.xr3t.codex` and `pkgs.xr3t.chatgpt` can be installed together:
their profile commands are distinct, and the desktop bundle is left intact.
The desktop app has its own runtime; the CLI package is not a required
dependency and must not replace files inside the signed app.

Codex clients can share `CODEX_HOME` (normally `~/.codex`), including
configuration, sessions and the managed app-server daemon. The CLI package
and its Home Manager module pin
`$CODEX_HOME/packages/app-server-daemon/current` to the CLI package in the
Nix store. The desktop app must not independently replace that selection.
The two releases have separate version schemes; compatibility of the
desktop's bundled runtime with the pinned CLI daemon is not established
by matching version numbers.

Inspect the selected CLI daemon with:

```sh
codex --version
codex app-server daemon version
readlink "${CODEX_HOME:-$HOME/.codex}/packages/app-server-daemon/current"
```

After a CLI upgrade, restart the daemon only after active work has
finished; a running daemon can still be the previous release. If the
desktop cannot attach to the pinned daemon, investigate compatibility
before changing the symlink or separating the clients' state. Do not
delete shared login or session data. Upstream's
[daemon lifecycle documentation](https://github.com/openai/codex/blob/rust-v0.174.0/codex-rs/app-server-daemon/README.md)
describes the selected package, restart behavior and managed
`daemon_updates = false` policy (distinct from desktop
`in_app_updates`). A Home Manager configuration using an XDG Codex home
must also ensure that the desktop uses the intended home; a GUI launch
need not inherit a terminal's environment.

Coexistence and shared-daemon attachment need a macOS runtime test.

## Updates and telemetry

`update.sh` follows OpenAI's stable Apple Silicon Sparkle appcast and pins
the versioned ZIP's SHA-256. The initial hash is from the
[Homebrew cask](https://github.com/Homebrew/homebrew-cask/blob/main/Casks/c/chatgpt.rb);
subsequent updates prefetch the ZIP and go through review. The install
check verifies the bundle version, ARM64 executable and Apple Developer
ID signature against OpenAI's team `2DC432GLL2`, without opening the app.

The package alone does not disable the embedded updater. OpenAI documents
a managed `requirements.toml` feature to turn off the app's update checks,
downloads and installations. Merge the following into the existing
`/etc/codex/requirements.toml` or applicable enterprise managed policy
without replacing other requirements:

```toml
[features]
in_app_updates = false
```

Restart the app and verify that Settings > General > In-app updates shows
Managed. Remove that feature from the applicable managed policy to restore
upstream updates. See
[Manage app updates](https://learn.chatgpt.com/docs/enterprise/manage-app-updates)
and [Managed configuration](https://learn.chatgpt.com/docs/enterprise/managed-configuration).
No module automatically changes the shared Codex requirements file.

The store bundle is read-only, but Home Manager's writable app copy may be
replaced by the updater if the policy does not apply. The flake's
`homeManagerModules.read-only-apps` protects such copies. Update the
package through `nix flake update xr3t`.

No application-wide telemetry switch has been verified for the desktop
app. The package does not claim to disable its analytics; account privacy
settings still apply. Codex's own analytics configuration is separate.

## Maintenance

Recheck the appcast, version and archive layout, executable and bundle
identifier, Apple signing team, supported macOS version, and managed
update and telemetry controls on each bump. Verify the signed bundle with
the macOS install check; the package does not modify upstream's code.
