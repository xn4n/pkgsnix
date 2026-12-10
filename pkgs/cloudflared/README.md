# cloudflared

[Cloudflare Tunnel](https://developers.cloudflare.com/tunnel/) connects a
private origin to Cloudflare over outbound connections. Packaged for Apple
Silicon macOS and Linux on x86-64 and ARM64.

**How it's installed:** pinned upstream binaries, without local compilation.
macOS checks the Cloudflare Developer ID signature without changing the binary.

## Not fully Nix-controlled

Upstream's tunnel code initializes Sentry with a built-in DSN for error
reporting. The release has no documented switch to disable that reporting,
and this package leaves the official binary unmodified on macOS and Linux.
Disabling it would require an upstream opt-out or a source build with a patch.
Recheck for such a switch when bumping the release. Normal tunnel traffic,
health metrics and error reporting are distinct from binary updates.

## Usage

With the pkgsnix overlay:

```nix
environment.systemPackages = [ pkgs.xn4n.cloudflared ];
```

Check the packaged CLI:

```sh
nix run github:xn4n/pkgsnix#cloudflared -- version --short
```

The package does not create a tunnel, publish a hostname or install a service.
For a remotely managed tunnel, create it in Cloudflare and store its token in
a restricted file outside the Nix store. Run
`cloudflared tunnel run --token-file /path/to/tunnel-token`. A published
hostname can map to a local origin such as `http://127.0.0.1:8080`.
Configure Cloudflare Access before publishing a private HTTP application.

## Updates and telemetry

The Nix-managed entry point sets `NO_AUTOUPDATE=true`, refuses flag
assignments that can override it, and refuses the top-level update command
and built-in service installation. Use the same entry point for manually
managed daemons; running the unwrapped binary under `libexec` bypasses
these controls. Update through the pkgsnix flake input.

## Maintenance

`update.sh` checks the GitHub asset digests and refreshes the pinned hashes.
Install checks run the CLI, exercise the update guard, and verify the
Developer ID signature on Apple Silicon. Recheck the asset list, license,
signing identity and upstream update or error-reporting options on a bump.
