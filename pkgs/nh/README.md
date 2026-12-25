# nh

[NH](https://github.com/nix-community/nh), from the official release binaries,
pinned by version and SHA-256 hash. No Rust compilation is performed.

**Systems:** `aarch64-darwin`, `x86_64-linux`, `aarch64-linux`.

**How it's installed:** upstream's prebuilt release; nothing compiles.

## Usage

```nix
environment.systemPackages = [ pkgs.xn4n.nh ];
```

The wrapper adds `nix-output-monitor` to PATH, matching the nixpkgs NH wrapper.
Nix and platform tools such as `darwin-rebuild` must be available in the caller's
PATH. Linux binaries use autoPatchelfHook for their Nix loader and runtime
libraries; the macOS binary is preserved. Upstream binary releases do not include
manpages or shell completion files.

## Updates and telemetry

Updates come from this flake (`nix flake update xn4n`).

## Maintenance

`update.sh` refreshes all platform hashes from the latest upstream release.
