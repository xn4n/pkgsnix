# dnscrypt-proxy

[DNSCrypt Proxy](https://github.com/DNSCrypt/dnscrypt-proxy) forwards DNS
queries using encrypted protocols such as DNSCrypt and DNS-over-HTTPS.
Packaged for Apple Silicon macOS and Linux on x86-64 and ARM64.

**How it's installed:** native upstream binaries, verified with the upstream
Minisign release key. No local compilation.

## Not fully Nix-controlled

On macOS and Linux this package installs the binary and configuration
examples. It does not provision a service or enforce a runtime configuration.
The operator supplies the configuration; for example, the upstream
`[sources]` settings can fetch signed resolver lists at runtime, and the
`[query_log]` settings can write local query logs. Resolver-list refreshes
update data, not the executable. A Nix-managed service and configuration can
pin resolver inputs and disable optional logging where required.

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
configuration directory before adapting them. There is no launchd or systemd
module in this package, and installing it does not change system DNS.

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
