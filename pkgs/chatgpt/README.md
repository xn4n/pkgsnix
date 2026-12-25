# chatgpt

OpenAI's official ChatGPT desktop app (Chat, Work and Codex), not ChatGPT
Classic, from the native Apple Silicon release ZIP on
`persistent.oaistatic.com`.

**Systems:** `aarch64-darwin`, macOS 14 or later per OpenAI's system
requirements. No Linux or Intel Mac package is exported by this flake.

**License:** unfree. This flake's own `packages` allow it; through the
overlay, the consuming nixpkgs config has to allow `chatgpt`.

**How it's installed:** upstream's prebuilt release, with the signed
`ChatGPT.app` unchanged under `$out/Applications` and a `bin/chatgpt`
launcher using the matching installed app copy when present. Nothing compiles.

## Not fully Nix-controlled

Applies to macOS, the only supported platform.

- **What escapes:** the embedded updater checks, downloads and installs
  releases unless a managed policy turns it off.
- **Why:** OpenAI's only switch is `in_app_updates = false` in the managed
  `requirements.toml`, which sits in `/etc/codex`, a file other tools also
  write. The nix-darwin module writes it only when
  `programs.chatgpt.manageUpdates = true`, so the package alone is not
  controlled.
- **What the package does:** the opt-in module option above; it is not
  merged into existing requirements.
- **What would close it:** making that option the default, once the module can
  merge into a requirements file it does not own. Recheck on each bump.

## Usage

```nix
# nix-darwin
environment.systemPackages = [ pkgs.xn4n.chatgpt ];
# or Home Manager
home.packages = [ pkgs.xn4n.chatgpt ];
```

The bundled app retains upstream's `com.openai.codex` identity.
The launcher is separate from the flake's existing Codex CLI package.

## Coexistence with Codex CLI

`pkgs.xn4n.codex` and `pkgs.xn4n.chatgpt` can be installed together:
their profile commands are distinct, and the desktop bundle is left intact.
The desktop app has its own runtime; the CLI package is not a required
dependency and must not replace files inside the signed app. Codex CLI is
the primary client: desktop releases must not pin, downgrade or delay its
updates. The install check rejects a desktop package that exports a
competing `bin/codex`.

Codex clients can share `CODEX_HOME` (normally `~/.codex`), including
configuration, sessions and the managed app-server daemon. The CLI package
and its Home Manager module pin
`$CODEX_HOME/packages/app-server-daemon/current` to the CLI package in the
Nix store. The desktop app must not independently replace that selection. The
managed update policy below also disables the daemon updater. For a
writable configuration managed outside Home Manager, use the separate
`programs.codex.pinAppServerDaemon` option described in the
[Codex README](../codex). Neither package changes authentication, sessions
or skills during installation.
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

Desktop updates run an additional macOS coexistence smoke check against
the current Nix Codex package. It builds a combined profile without
ignoring collisions, checks the command paths and bundle identity, runs
Codex's version command and checks the daemon pin in an isolated
`CODEX_HOME` without changing its configuration. Run it locally with:

```sh
nix build .#packages.aarch64-darwin.chatgpt.tests.coexistence
```

This test does not launch the desktop GUI, start a daemon, authenticate,
or prove the desktop's app-server protocol compatibility. If desktop
runtime incompatibility is found, hold or revert its update rather than
downgrade Codex or replace the daemon. Codex releases do not depend on
this test or the desktop release.

## Updates and telemetry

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
The nix-darwin module can instead manage the system policy declaratively:

```nix
{
  imports = [ inputs.xn4n.darwinModules.chatgpt ];
  programs.chatgpt.manageUpdates = true;
  # Existing managed requirements belong here, if any:
  # programs.chatgpt.requirements.features.in_app_browser = false;
}
```

This is opt-in, does not install the app, and writes
`/etc/codex/requirements.toml` with both `in_app_updates = false` and
`daemon_updates = false`. The latter blocks the upstream daemon updater,
including an explicit daemon update, while Nix remains free to update the
CLI. The system file is shared by local Codex clients; migrate existing
requirements into `programs.chatgpt.requirements` before enabling the
module, rather than managing the same file twice. The two update flags
are forced off; other requirements supplied to the option are preserved.
Disable `manageUpdates` to stop managing the file and remove other managed
policies if restoring upstream updates. Neither the module nor the
package restarts the daemon or changes user config or login data. Confirm
the desktop shows Managed after restarting it; the local policy is not a
proof that a particular desktop release honors it.

The store bundle is read-only, but Home Manager's writable app copy may be
replaced by the updater if the policy does not apply. The flake's
`homeManagerModules.read-only-apps` protects such copies. Update the
package through `nix flake update xn4n`.

No application-wide telemetry switch has been verified for the desktop
app. The package does not claim to disable its analytics; account privacy
settings still apply. Codex's own analytics configuration is separate.

## Maintenance

`update.sh` follows OpenAI's stable Apple Silicon Sparkle appcast and pins
the versioned ZIP's SHA-256. The initial hash is from the
[Homebrew cask](https://github.com/Homebrew/homebrew-cask/blob/main/Casks/c/chatgpt.rb);
subsequent updates prefetch the ZIP and go through the same automatic PR
validation and serialized publication as other packages, including the
desktop coexistence smoke check. Failed checks prevent publication of
that desktop update, not Codex updates. The install
check verifies the bundle version, ARM64 executable and Apple Developer
ID signature against OpenAI's team `2DC432GLL2`, without opening the app.

Recheck the appcast, version and archive layout, executable and bundle
identifier, Apple signing team, supported macOS version, and managed
update and telemetry controls on each bump. Verify the signed bundle with
the macOS install check; the package does not modify upstream's code.
