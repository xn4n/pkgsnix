# rex-app

[Rex for Mac](https://www.superlogical.com/rex/docs), Superlogical's terminal:
the signed Rex.app and one terminal command, `rex`, backed by the server and
CLI binary in the app bundle. Includes the terminfo entry and SSH guard. The
CLI and server without the app are [`rex-server`](../rex-server); install one
of the two, as both provide `rex`.

**Systems:** `aarch64-darwin` (macOS 15 or later).

**License:** unfree. This flake's own `packages` allow it; through the
overlay, the consuming nixpkgs config has to allow `rex-app`.

**How it's installed:** upstream's prebuilt, untouched signed bundle. No
compilation.

## Unpinned

Applies to macOS.

- **What escapes:** the signed app checks for app updates, and its server
  version can be switched to a downloaded or source-built server that runs
  outside the store.
- **Why:** both are settings inside the app (**Settings → General → App
  Version**, **Settings → Server → Server Version**), and upstream documents
  no managed preference or environment variable for them. Its [privacy
  page](https://www.superlogical.com/rex/docs/security/privacy) says the update
  check can't be turned off. The signed bundle cannot be patched.
- **What the package does:** the Nix launcher uses the bundled helper, and the
  read-only-apps module protects Home Manager copies. Nothing stops the app
  from reaching its appcast host.
- **What would close it:** an upstream switch for update checks and server
  source. Recheck on each bump.

## Usage

```nix
environment.systemPackages = [ pkgs.xn4n.rex-app ];
```

For Home Manager, add the same package to `home.packages`, or import
`inputs.xn4n.homeManagerModules.rex` and set `rex.enable = true;` (see
[modules](../../modules/README.md#rex)). The app manages the local server; the
module does not register a separate service. With the app's server running, use
`rex server status` in a terminal. Do not run `rex server start` alongside the
app to start another server.

`pkgs.xn4n.rex`, the former name, still works on macOS and prints a warning.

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
[no usage telemetry](https://www.superlogical.com/rex/docs/security/privacy).

## Maintenance

`update.sh` follows the macOS stable appcast, including rebuilds of the same
version. The terminfo entry and the SSH guard come from the upstream flake
that `rex-server` pins.

Native macOS CI checks the app signature and the bundled binary, and runs
the CLI against that binary as a single local server on an isolated socket.
This smoke test does not drive the GUI or test the updater UI.
