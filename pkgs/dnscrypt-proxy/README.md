# dnscrypt-proxy

[DNSCrypt Proxy](https://github.com/DNSCrypt/dnscrypt-proxy) forwards DNS
queries using encrypted protocols such as DNSCrypt and DNS-over-HTTPS.

**Systems:** `aarch64-darwin`, `x86_64-linux`, `aarch64-linux`.

**How it's installed:** native upstream binaries, verified with the upstream
Minisign release key. No local compilation. macOS is pinned to 2.1.21 for now;
see Maintenance.

## Usage

With the pkgsnix overlay enabled:

```nix
environment.systemPackages = [ pkgs.xn4n.dnscrypt-proxy ];
```

Or check the binary without changing system DNS:

```sh
nix run github:xn4n/pkgsnix#dnscrypt-proxy -- -version
```

The upstream example TOML and related files are under
`share/dnscrypt-proxy` in the package output. Copy the examples to a writable
configuration directory before adapting them. Installing just the package does
not start a service or change system DNS.

### Services

```nix
{
  # On macOS use inputs.xn4n.darwinModules.dnscrypt-proxy instead.
  imports = [ inputs.xn4n.nixosModules.dnscrypt-proxy ];
  services.dnscrypt-proxy.enable = true;
}
```

Both modules default to the pkgsnix binary, with no overlay required. The
service listens on `127.0.0.1:53` by default; that port must be free.

- **NixOS:** Reuses the native systemd unit. As in the native module, enabling
  it defaults the system nameserver to `127.0.0.1`. Set
  `networking.nameservers` explicitly to keep another system resolver.
- **macOS:** Reuses the native nix-darwin launchd daemon and its
  `_dnscrypt-proxy` user. It does not change the network service's DNS
  settings.

`services.dnscrypt-proxy.settings` overrides the bundled release's example.
Use `upstreamDefaults = false` for a configuration from scratch or `configFile`
for a complete custom TOML file. In generated configuration, relative
resolver-list cache filenames are placed under `/var/cache/dnscrypt-proxy`
on NixOS or `/var/lib/dnscrypt-proxy` on macOS. In a custom `configFile`, use
writable absolute cache paths. The native units log to the journal on NixOS
and to `/var/lib/dnscrypt-proxy/dnscrypt-proxy.log` on macOS.

## Configuration

Runtime behavior follows the supplied configuration, not the package. Each
`[sources]` entry fetches a resolver list, verifies it against the entry's
`minisign_key` and refreshes it every `refresh_delay` hours; a `file` in
`[query_log]` or `[nx_log]` writes local query logs. Resolver lists are data
and never replace the executable. A configuration with only `[static]`
servers and no log `file` fetches no lists and writes no query logs.

## Updates and telemetry

Update the pkgsnix input to change the installed binary. Upstream documents
binary upgrades as replacing the executable, not as an in-app update. The
example configuration does not enable local query logging by default.
Resolver selection, resolver-list refresh, and logging follow the supplied
configuration.

## Maintenance

`update.sh` pins the Linux archives and their detached signatures with
SHA-256 in `hashes.json`. macOS has its own pin in `darwin.json`, which
`update.sh` leaves alone: upstream's macOS ZIP for 2.1.22 holds a 2.1.21
executable, so macOS stays on the 2.1.21 ZIP. When a later macOS ZIP
reports its own version, pin it in `darwin.json` (version, archive hash and
signature hash) or fold macOS back into `update.sh`.

Every build checks the signature before unpacking and runs
`dnscrypt-proxy -version` after installing, which fails if an archive's
executable reports another version. Recheck the asset names, release key,
example configuration and runtime update behavior on a bump.
