# rex

[Rex](https://www.superlogical.com/rex/docs) is Superlogical's terminal
multiplexer. On macOS, the package installs the signed Rex.app and one
terminal command, `rex`, backed by the binary in the app bundle. On Linux it
installs the CLI/server without a GUI, with the existing `rex-open` alias.
Both variants include the terminfo entry and SSH guard.

**Systems:** `aarch64-darwin` (macOS 15 or later), `x86_64-linux` (requires
SSE4.2), `aarch64-linux`.

**License:** unfree. This flake's own `packages` allow it; through the
overlay, the consuming nixpkgs config has to allow `rex`.

**How it's installed:** upstream's prebuilt binaries, including the untouched
signed bundle on macOS. No compilation.

## Not fully Nix-controlled

Applies to macOS (the app). On Linux the package installs the CLI/server
without the app, so neither setting below exists there and Linux counts as
fully controlled.

- **What escapes:** the signed app checks for app updates, and its server
  version can be switched to a downloaded or source-built server that runs
  outside the store.
- **Why:** both are settings inside the app (**Settings → General → App
  Version**, **Settings → Server → Server Version**), and upstream documents
  no managed preference or environment variable for them. The signed bundle
  cannot be patched.
- **What the package does:** the Nix launcher uses the bundled helper, and the
  read-only-apps module protects Home Manager copies. Nothing stops the app
  from reaching its appcast host.
- **What would close it:** an upstream switch for update checks and server
  source. Recheck on each bump.

## Usage

```nix
environment.systemPackages = [ pkgs.xn4n.rex ];
```

For Home Manager, add the same package to `home.packages`, or import
`inputs.xn4n.homeManagerModules.rex` and use:

- `rex.enable = true;` on Apple Silicon macOS. The app manages the local
  server; the module does not register a separate service. With the app's
  server running, use `rex server status` in a terminal.
- `rex.server.enable = true;` on Linux. The module enables the upstream
  personal systemd service. It is not available on macOS.

The upstream Home Manager options `programs.rex.*` remain available for
configuration, terminfo and the SSH guard. The upstream
`services.rex.enable` option starts a personal server on Linux only.
The [NixOS module](https://www.superlogical.com/rex/docs/linux/installation)
(`inputs.xn4n.nixosModules.rex`) retains `services.rex.enable` for a shared
server and `services.rex.loginServer.enable` for separate accounts.

### Migration

Replace `pkgs.xn4n.rex-app` with `pkgs.xn4n.rex` and remove any duplicate
`rex` entry. Existing macOS `rex.enable` configurations need no change.
There is no macOS CLI-only package or compatibility alias. On macOS, use
`rex open` instead of the old `rex-open` command. Stop any separately
started server before letting the app start its own; stopping a server
interrupts its live sessions. Do not run `rex server start` alongside the app
to start another server.

## Updates and telemetry

In Rex for Mac, set **Settings → Server → Server Version** to **Bundled**.
The app then uses the helper in its signed bundle; the Nix CLI launcher also
uses that helper, never a downloaded server. The [upstream settings](https://www.superlogical.com/rex/docs/reference/mac-settings)
allow users to choose a downloaded or source-built server instead. A download
does not overwrite the Nix store, but the app can start it outside the store.
This package does not enforce the app's server selection. Select **Bundled**
and restart the app's server if switching from another source.

The signed app still checks for app updates. Disable automatic download and
installation in Settings → General → App Version (the Update Channel info
button), and update the flake input and rebuild instead. The
[read-only-apps module](../../modules/README.md#read-only-apps) protects Home
Manager copies from replacement by a normal user process. The package does
not modify app preferences. Upstream documents
[no usage telemetry](https://www.superlogical.com/rex/docs/reference/privacy).

## Maintenance

The `rex` updater checks both the macOS stable appcast (including rebuilds)
and the Linux stable release API (preview only when no stable release is
available), keeping separate pins in one update PR. The pinned upstream
Linux flake also supplies terminfo, the SSH guard and the unmodified upstream
modules. Recheck its files and Linux PAM/loader setup on a bump.

Native macOS CI checks the app signature and the bundled binary, and runs
the CLI against that binary as a single local server on an isolated socket.
This smoke test does not drive the GUI or test the updater UI.
