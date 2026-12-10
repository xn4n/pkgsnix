# dnscrypt-proxy

[DNSCrypt Proxy](https://github.com/DNSCrypt/dnscrypt-proxy) forwards DNS
queries using encrypted protocols such as DNSCrypt and DNS-over-HTTPS.
Packaged for Apple Silicon macOS and Linux on x86-64 and ARM64.

**How it's installed:** native upstream binaries, verified with the upstream
Minisign release key. No local compilation.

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
not start a service or change system DNS. There is no macOS launchd module.

### NixOS service

```nix
{
  imports = [ inputs.xn4n.nixosModules.dnscrypt-proxy ];
  services.dnscrypt-proxy.enable = true;
}
```

The module uses the native NixOS systemd unit and defaults to the pkgsnix
binary, with no overlay required. It listens on `127.0.0.1:53` by default.
As with the native NixOS module, enabling it sets the system nameserver to
`127.0.0.1` by default; set `networking.nameservers` explicitly when using
another system resolver. Port 53 must not already be in use on that address.

`services.dnscrypt-proxy.settings` overrides the bundled release's example.
Use `upstreamDefaults = false` for a configuration from scratch or `configFile`
for a complete custom TOML file. In generated configuration, relative
resolver-list cache filenames are placed under `/var/cache/dnscrypt-proxy`.
For a custom `configFile`, specify writable absolute cache paths there.
Optional log files should use absolute paths under `/var/log/dnscrypt-proxy`;
without a configured log file the service logs to the journal.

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

`update.sh` pins the official archives and their detached signatures with
SHA-256. Every package build checks the signature before unpacking and runs
`dnscrypt-proxy -version` after installing. Recheck the asset names, release
key, example configuration and runtime update behavior on a bump.
