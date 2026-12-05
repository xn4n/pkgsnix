# rex

[Rex](https://www.superlogical.com/rex/docs), Superlogical's multiplexer for
all work: the `rex` command, which is both the CLI and the Rex server, from
upstream's release archive (unfree), with the files upstream's own
[Nix flake](https://www.superlogical.com/rex/docs/linux/installation) adds
and its NixOS and Home Manager modules. Nothing is compiled.

Systems: Apple Silicon macOS (`aarch64-darwin`), and Linux on x86-64 and
ARM64 (`x86_64-linux` and `aarch64-linux`). Linux x86-64 requires SSE4.2.

The package installs what upstream's flake installs:

- `bin/rex`, and `bin/rex-open`, which runs it as `rex open` (for
  `BROWSER=rex-open`);
- `share/terminfo`: the `xterm-rex` terminal type (alias `rex`), in both the
  Linux and the macOS layout;
- `share/rex/ssh_config.d/50-rex.conf`: the ssh guard, which keeps
  `TERM=xterm-rex` from reaching hosts that lack the entry.

The macOS binary keeps its linker signature. On Linux the binary uses the
Nix store loader and can locate PAM at runtime. The native macOS GUI and
its embedded server are packaged as [`rex-app`](app) in this package family.

The package follows the stable release when available and otherwise follows
the preview channel, as upstream's install script does.

**How it's installed:** upstream's prebuilt release, with the files and
modules of upstream's own Nix flake; nothing compiles.

## Usage

```nix
{ environment.systemPackages = [ pkgs.xr3t.rex ]; }
```

Installing the package alone puts the terminfo entry in the profile but
doesn't add the ssh guard to any ssh_config; `rex terminfo setup` sets both
up for the account, or a module below does it declaratively. See
[upstream's docs](https://www.superlogical.com/rex/docs/linux/installation.md#the-ssh-fallback).

The NixOS module and the Home Manager CLI/service options come from the pinned
upstream release; their `package` options default to this flake's `rex`
(`xr3t.packages.<system>.rex`). For those options, see
`nixos-module.nix` and `home-manager-module.nix` in that flake
(`nix build .#rex.flake` here unpacks it), and
[upstream's docs](https://www.superlogical.com/rex/docs). A configuration
that also imports upstream's flake should import only one of the two
module sets: both declare the same options.

### NixOS: `nixosModules.rex`

```nix
{
  imports = [ inputs.xr3t.nixosModules.rex ];
  services.rex.enable = true;
}
```

- `services.rex.enable`: one shared server as the system user `rex`, on
  `/run/rex/server.sock`; members of the `rex` group can connect.
- `services.rex.loginServer.enable`: a root process that maps each caller to
  an account (`services.rex.loginServer.accounts`) and runs a server per
  account as that account. The accounts themselves are declared with
  `users.users`. The two modes can't both be on.
- Either mode installs `rex` for every user, the terminal type, and the ssh
  guard in `/etc/ssh/ssh_config`.
- Changing socket options restarts a running server at the next switch,
  ending its sessions.

### Home Manager: `homeManagerModules.rex`

This module adds two independent-mode selectors, both off by default:

- `rex.enable = true;` installs Rex.app on Apple Silicon macOS. The app runs
  its bundled server, with no additional service.
- `rex.server.enable = true;` installs the standalone CLI/server, without
  Rex.app. On Linux it also enables upstream's personal systemd user service;
  on macOS run `rex server start` manually.
- Enabling both modes, or enabling the app alongside the upstream service,
  fails evaluation. The app mode does not enable the standalone CLI.

```nix
{
  imports = [ inputs.xr3t.homeManagerModules.rex ];
  rex.server.enable = true;
}
```

The original upstream options remain available:

```nix
{
  imports = [ inputs.xr3t.homeManagerModules.rex ];
  programs.rex.enable = true; # rex, ~/.terminfo, the ssh guard
  programs.ssh.enable = true; # Home Manager writes ~/.ssh/config only with it
  services.rex.enable = true; # Linux only: a personal server, systemd user unit `rex`
}
```

- `programs.rex.config` writes `~/.config/rex/init.lua`.
- `programs.rex.sshGuard = false` is needed with OpenSSH older than 7.8,
  which rejects the guard's `Match exec` with `SetEnv`.
- `services.rex` starts at login and stops at logout; `loginctl
  enable-linger` keeps it running. It errors on macOS, where the Rex app
  runs the server: enable `programs.rex` only.

nix-darwin has no Rex module, upstream or here: on a Mac, use the package or
the Home Manager module.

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
then preview, and pins that release's flake by its immutable URL
(`https://pkgs.superlogical.com/rex/nix/<channel>/<version>.tar.gz`) and NAR
hash. The flake's `sources.json` must name the same release, commit, URLs and
sha256s as the API, and each archive is checked against that sha256. The
binary has no Developer ID signature to check. Updates pass through a pull
request: Rex runs shells and agents with the user's access, and the modules
come from upstream as they are.

## Maintenance

On a bump:

- Check that each platform archive still contains `rex` at its top level,
  and that the flake still ships `xterm-rex.bin`, `50-rex.conf`,
  `nixos-module.nix` and `home-manager-module.nix` (`update.sh` fails
  without them).
- Diff the flake's `flake.nix` against the last pin: the package here
  copies its install phase (files, patchelf order for patchelf#674, PAM in
  the runpath), so a change there belongs in `package.nix` too.
- The modules are imported as they are, with `self` set to this flake, so
  they find `self.packages.<system>.rex`. If upstream's modules start using
  other outputs of their flake, `nixos-module.nix` and `home-module.nix` here
  need them.
