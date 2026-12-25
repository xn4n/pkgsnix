# cf

The official [Cloudflare CLI](https://developers.cloudflare.com/cf/) for the
Cloudflare API and Workers. It installs the `cf` and `cloudflare` commands. It
is not the `cloudflared` tunnel connector.

**Systems:** `aarch64-darwin`, `x86_64-linux`, `aarch64-linux`.

**How it's installed:** upstream npm releases with a pinned dependency lock
and Node.js 24 LTS. No npm lifecycle scripts or local compilation.

## Usage

With the pkgsnix overlay:

```nix
environment.systemPackages = [ pkgs.xn4n.cf ];
```

Inspect a command without signing in:

```sh
nix run github:xn4n/pkgsnix#cf -- schema zones list
```

Installing the package does not sign in, deploy projects or change Cloudflare
resources. Commands that modify a project can still install dependencies
into that project according to its package manager and configuration.

## Updates and telemetry

The Nix package disables the background update check, refuses
`cf self-update` and does not delegate to an npm-installed copy in a project.
Use the pkgsnix input to update, and invoke a project's own npm script
explicitly when its pinned CLI is intended.

Usage telemetry defaults to off. An explicit upstream preference or
`CF_SEND_TELEMETRY` can still opt in; `DO_NOT_TRACK=1` forces it off.
Workers dependency metadata is separately disabled by default through
`CLOUDFLARE_DEPENDENCIES_INSTRUMENTATION=false`; set it to `true` to opt in.

## Maintenance

`update.sh` pins npm's latest stable release and verifies the tarball
integrity against the registry before writing the lock. Recheck the
update/telemetry patches when upstream changes the bundled JavaScript.
Install checks cover both commands, offline schema, the update guard,
telemetry status, Sharp and the native workerd runtime.
