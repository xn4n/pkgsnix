# cua-driver

[cua-driver](https://github.com/trycua/cua) (the Rust driver, releases
`cua-driver-rs-v<version>`), the desktop control driver behind Hermes'
`computer_use` tool. Upstream's release binaries, patched to find their
libraries in the store.

**Systems:** `x86_64-linux`, `aarch64-linux`.

**How it's installed:** upstream's prebuilt release; nothing compiles.
The Wayland helper stays beside the driver. Since 0.87.0 the cursor overlay
is built into the driver; upstream no longer ships `cua-cursor-theme`.

## Unpinned

Concerns Linux, the only supported platform.

1. **What escapes Nix:** invoking the underlying binary directly with
   `update --apply` can install a second copy outside the store. The
   automatic update check present in older releases is no longer run by
   0.88.2; [checks are explicit](https://github.com/trycua/cua/blob/cua-driver-rs-v0.88.2/libs/cua-driver/rust/crates/cua-driver/src/version_check.rs).
2. **Why:** `manifest` reports the actual executable behind the wrapper.
   The [upstream ownership check](https://github.com/trycua/cua/blob/cua-driver-rs-v0.88.2/libs/cua-driver/rust/crates/cua-driver/src/updater.rs)
   recognizes pacman, a host app, or the Python package, not Nix.
3. **What the package and modules do:** the public `bin/cua-driver`
   refuses `update --apply`; the Hermes modules point to this entry point
   and prevent Hermes from replacing the custom driver.
4. **What would close the gap:** an upstream Nix ownership check or a way
   to disable the release installer in all invocations. Recheck on a bump.

## Usage

The hermes-agent modules (NixOS and Home Manager) can point Hermes at this
package instead of the copy `hermes computer-use install` downloads:

```nix
services.hermes-agent.cuaDriver.enable = true;
```

This writes `HERMES_CUA_DRIVER_CMD=<package>/bin/cua-driver` to Hermes'
`.env`, which Hermes reads before its own package manager, and the legacy
update-check opt-out `CUA_DRIVER_RS_UPDATE_CHECK=0` (ignored by 0.88.2,
retained for older driver versions). `hermes computer-use status` then reports "custom binary from HERMES_CUA_DRIVER_CMD", and
`hermes update` leaves the driver alone.

Hermes accepts any cua-driver from 0.20.0 whose `cua-driver manifest` lists
the subcommands and flags it needs, so this package can be newer than the one
Hermes' own lock pins.

## Updates and telemetry

`bin/cua-driver` is a wrapper around upstream's binary:

- Telemetry (content-free PostHog events, on by default upstream) is off:
  the wrapper sets `CUA_DRIVER_RS_TELEMETRY_ENABLED=0` unless `DO_NOT_TRACK`,
  `CUA_DRIVER_RS_TELEMETRY_ENABLED`, `CUA_TELEMETRY_ENABLED` or
  `CUA_TELEMETRY` is set, or `~/.cua-driver/config.json` has
  `telemetry_enabled`. Turn it back on with `cua-driver telemetry enable`.
  Hermes turns it off for the driver it starts unless its
  `computer_use.cua_telemetry` is true.
- There is no hourly background update check in 0.88.2. `cua-driver
  check-update` and the MCP `check_for_update` tool still check when
  explicitly invoked. The old `CUA_DRIVER_RS_UPDATE_CHECK` variable and
  `update_check_enabled` setting no longer control the driver.
- `cua-driver update --apply` is refused: it runs upstream's installer, which
  installs another copy outside the store. Updates come from this flake.

Upstream's MCP launch command (`cua-driver manifest`) names the binary behind
the wrapper. Clients that start it directly bypass the wrapper; Hermes sets
its own telemetry preference for the driver it starts.

## Maintenance

`update.sh` follows upstream's releases and checks each download against the
release's `SHA256SUMS`.

On a bump, recheck the output of

```sh
cua-driver manifest | jq '.binary_version, [.subcommands[] | {name, args: [.args[]?.name]}]'
```

against `_CUA_DRIVER_RUNTIME_CONTRACT_ARGS` in Hermes'
`tools/computer_use/cua_backend_driver.py`.
