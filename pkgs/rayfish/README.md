# rayfish

A Nix package and service module for [Rayfish](https://rayfish.xyz), a P2P mesh
VPN built on iroh. One `module.nix` covers both nix-darwin (launchd) and NixOS
(systemd).

The package uses upstream prebuilt release binaries and does not compile
Rayfish locally. The pinned release (`version` in `hashes.json`) has SHA-256
checksums for:

- Apple Silicon macOS (`aarch64-darwin`)
- ARM64 Linux (`aarch64-linux`)
- x86_64 Linux (`x86_64-linux`)

On Linux the binaries are patched with `autoPatchelfHook` so they
run on NixOS.

**How it's installed:** upstream's prebuilt release; nothing compiles.

## Usage

```nix
{
  inputs.xn4n.url = "github:xn4n/pkgsnix";
  inputs.xn4n.inputs.nixpkgs.follows = "nixpkgs";

  # nix-darwin
  darwinConfigurations.<host> = nix-darwin.lib.darwinSystem {
    modules = [
      inputs.xn4n.darwinModules.rayfish
      { services.rayfish.enable = true; }
    ];
  };

  # NixOS
  nixosConfigurations.<host> = nixpkgs.lib.nixosSystem {
    modules = [
      inputs.xn4n.nixosModules.rayfish
      { services.rayfish.enable = true; }
    ];
  };
}
```

`darwinModules.rayfish` and `nixosModules.rayfish` are the same module. It
detects nix-darwin from the `launchd` option.

## Options

| Option | Default | Platform | Description |
|---|---|---|---|
| `services.rayfish.enable` | `false` | both | Run the Rayfish daemon and put `ray` on `PATH`. |
| `services.rayfish.package` | this flake's package | both | Rayfish package to run. No overlay needed. |
| `services.rayfish.resolver.enable` | `true` | both | Resolve `.ray` names through Rayfish's DNS (`200::53`) instead of another VPN's local resolver. macOS: writes `/etc/resolver/ray`. NixOS: enables systemd-resolved (`mkDefault`), and Rayfish's Magic DNS sets `200::53` and its `.ray` domains on `rayfish0` over D-Bus. With another VPN owning `/etc/resolv.conf`, Rayfish also adds `200::53` ahead of that VPN's resolver there. |
| `services.rayfish.rayFix.enable` | `true` | macOS | Install `sudo ray-fix`, which points the Rayfish DNS and active peer routes back at the Rayfish utun after Rayfish or another VPN replaces a utun interface or address. |
| `services.rayfish.logFilter` | `null` | both | `RUST_LOG` for the daemon, e.g. `"info,iroh::net_report=error"` to drop the "IPv4 address detected by QAD varies by destination" warnings behind hard NAT. Replaces Rayfish's own filters, so its daily file log loses `rayfish=debug` detail. |

## Service

- **macOS:** launchd daemon `com.rayfish.vpn`, logging to
  `/var/log/rayfish.log`, upstream's plist (`KeepAlive`), except that it waits
  for the Nix store to be mounted at boot and turns automatic updates off
  before the daemon starts.
- **NixOS:** systemd unit `rayfish.service`, upstream's unit (`ray up`'s) with
  the binary in the store: ordered after the network managers, restarted on
  failure, and `ray daemon --cleanup` on stop to undo DNS and exit-node
  changes the daemon left behind. Like upstream, it runs as root with no
  sandbox.

Both run the binary straight from the Nix store.

## The `ray` guard

The `ray` on `PATH` is a wrapper that refuses commands that would install,
replace, or install the service outside Nix: `install`, `uninstall`,
`auto-update`, `config set auto-update on`, `update` and its alias `upgrade`
(except `--check`/`--list`), and `sudo ray up`. The install check runs the
guard against each of them. The web UI has a switch for automatic updates that
the guard doesn't cover; the module does (see Updates and telemetry).

`sudo ray stop`, `sudo ray start` and `sudo ray restart` act on the
Nix-managed service instead: on macOS they unload, load or kickstart the
`com.rayfish.vpn` launchd job, and on Linux they call `systemctl` on
`rayfish.service`. On macOS a stopped daemon stays stopped until `ray start`
or the next boot.

Everything else passes through to the real binary at `libexec/rayfish/ray`.

Upgrade by updating the flake input (`nix flake update xn4n`), not with
`ray update`.

After an earlier `sudo ray up`, remove the service it installed before
switching (on macOS, `sudo rm /Library/LaunchDaemons/com.rayfish.vpn.plist`),
since `ray uninstall` is blocked.

## Updates and telemetry

- **Automatic updates: off.** Upstream ships them off, but the web UI can turn
  them on, and the daemon, which runs as root, would then replace its own
  binary in the store. The daemon reads the setting (`auto_update` in
  `settings.toml`) only when it starts, so the module sets it back to `false`
  before every start: the web UI's switch never takes effect. Without the
  module, leave that switch off.
- **`ray update`** is refused by the `ray` guard (above).

`update.sh` checks the latest upstream release and rewrites `hashes.json`; the
update reaches `main` through a pull request.

Consumers pick it up with `nix flake update xn4n`.

It skips v0.5.23: upstream replaced that release's x86_64 Linux binary after
publishing it, with one that holds unreleased code under the same version.

## Outputs

- `packages.<system>.rayfish`
- `pkgs.xn4n.rayfish` through `overlays.default`
- `darwinModules.rayfish`, `nixosModules.rayfish`
