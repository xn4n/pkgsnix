# rex-server

The server and CLI of [Rex](https://www.superlogical.com/rex/docs),
Superlogical's terminal multiplexer, without the app. Upstream ships both as
one binary, `rex`, also installed as `rex-open` (`rex open`, for
`BROWSER=rex-open`). Includes the terminfo entry and SSH guard. On macOS,
[`rex-app`](../rex-app) already includes the server and CLI; install one of
the two, as both provide `rex`.

**Systems:** `aarch64-darwin`, `x86_64-linux` (requires SSE4.2),
`aarch64-linux`.

**License:** unfree. This flake's own `packages` allow it; through the
overlay, the consuming nixpkgs config has to allow `rex-server`.

**How it's installed:** upstream's prebuilt binaries. No compilation.

## Usage

```nix
environment.systemPackages = [ pkgs.xn4n.rex-server ];
```

Installing it starts nothing. A `rex` command starts a local server when none
runs, unless given `--autostart=false`, and `rex -S ssh://alice@build.example.com ls`
uses one on another machine.

To run the server as a service on Linux, import the
[`rex` modules](../../modules/README.md#rex): Home Manager for a personal
server, NixOS for a shared or login server. On macOS there is no service:
upstream's `rex server install` supports only Linux and Windows. Start one
with `rex server start`.

`pkgs.xn4n.rex`, the former name, still works on Linux and prints a warning.

## Updates and telemetry

The server and CLI never check for updates, and by default make no outbound
connection
([upstream's list](https://www.superlogical.com/rex/docs/security/privacy)).
There is no usage telemetry.

`rex server install ssh://HOST` installs Rex on another machine with
upstream's install script, outside Nix.

## Maintenance

`update.sh` follows the stable release API (preview only when no stable
release is available) and checks it against upstream's flake for the same
release, which it pins too: the flake supplies the terminfo entry, the SSH
guard and the unmodified upstream modules. On a bump, recheck its files, the
Linux PAM and loader setup, and that the server still makes no update check.
