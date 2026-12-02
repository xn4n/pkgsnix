# rex

[Rex](https://www.superlogical.com/rex/docs), Superlogical's multiplexer for
all work: the `rex` command, which is both the CLI and the Rex server, from
upstream's release archive (unfree). Nothing is compiled.

Systems: Apple Silicon macOS (`aarch64-darwin`), and Linux on x86-64 and
ARM64 (`x86_64-linux` and `aarch64-linux`). Linux x86-64 requires SSE4.2.

The macOS binary keeps its linker signature. On Linux the binary uses the
Nix store loader and can locate PAM at runtime. Rex for Mac is distributed
separately to beta testers through Discord sign-in.

Rex is in testing. Until upstream publishes a stable release, the package
follows the preview channel, as upstream's install script does.

## Usage

```nix
{ environment.systemPackages = [ pkgs.xr3t.rex ]; }
```

The package doesn't install Rex's terminal type (`xterm-rex`) or its ssh
fallback, which upstream's own Nix flake adds from files outside the release
archive; `rex terminfo setup` installs both for the account. See
[upstream's docs](https://www.superlogical.com/rex/docs/linux/installation.md#the-ssh-fallback).

## Updates and telemetry

Upstream's [privacy page](https://www.superlogical.com/rex/docs/reference/privacy.md)
lists every connection Rex makes: the `rex` command has no update check,
self-update or telemetry, and connects only to the servers it is given
and, when turned on, Tailscale.
Nothing in this package turns anything off. Updates come from this flake
(`nix flake update xr3t`).

Rex for Mac, the app this package doesn't include, checks for updates with
Sparkle at launch and once a day, and upstream says that check can't be
turned off; whether it downloads and installs them on its own is set in
Settings > General > App Version (the info button beside Update Channel).

`update.sh` reads the newest release from upstream's release API
(`https://blob.superlogical.com/api/releases/rex/<channel>`), stable first,
then preview, and checks the archive against the sha256 the API lists. The
binary has no Developer ID signature to check. Updates pass through a pull
request: Rex runs shells and agents with the user's access.

## Maintenance

On a bump, check that each platform archive still contains `rex` at its top
level. The Linux binary patching follows upstream’s
[Nix flake](https://pkgs.superlogical.com/rex/nix/preview.tar.gz).
