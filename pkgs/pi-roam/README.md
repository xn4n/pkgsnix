# pi-roam

[Pi Roam](https://pi.dev/download) server and CLI (`pi-roam`), assembled from
the upstream stable channel release archives:

- `pi-roam` (JavaScript server bundle and plugins)
- `node` (Node.js 26 and `esbuild`, as required by upstream's `engines.node >= 26.15.1`)
- `pi-env` (the machine agent daemon binary), for every system upstream ships:
  over SSH, the server puts the one of a host's system on that host

The layout under `$out/lib/pi-roam` mirrors the upstream installer layout so
`bin/pi-roam` resolves its bundled `node/bin/node`, `node/bin/esbuild`, and
`pi-env/pi-env-<platform>-<arch>/pi-env` without running the upstream shell
installer. On Linux, `node` is patched with `patchelf` setting `rpath` before
the interpreter (for huge-page alignment). One line of the Radius plugin
(`plugins/radius/agent-cli.ts`) is patched: with `PI_ROAM_AGENT_NO_SERVICE=1`,
which only the Home Manager module's service sets, it passes
`--no-service` to `pi-env install`.

**Systems:** `aarch64-darwin`, `x86_64-linux`, `aarch64-linux`. The macOS
desktop app (`apps/roam-mac`) is not packaged here.

**How it's installed:** prebuilt upstream archives pinned by SRI SHA-256 hash;
nothing compiles.

## Unpinned

Concerns macOS and Linux.

1. **What escapes Nix:** enrolling the device with Radius (from the app) copies
   the bundled `pi-env` into the user's data directory and runs it there as a
   user service. The server installs its own build over that copy only when it
   is newer, so a flake rollback or removing the package leaves the copy in
   place. No download of `pi-env` was found, and before enrolment there is no
   copy and no service.
2. **Why:** `pi-env install` keeps a newer installed binary unless it is given
   `--force`.
3. **What the package and modules do:** the Home Manager module's
   `services.pi-roam` runs the agent from the package (see "Radius agent");
   the copy is still made, but no service runs it. The package without that
   service, and a device enrolled before it, keep the behavior above. No
   update of Pi Roam itself or telemetry exporter was found, and an idle
   server with no sign-in made no outbound connection.
4. **What would close the gap:** an audit of the module's agent. Still to
   check, and again on a bump: traffic after a provider or Radius sign-in,
   the agent enrolled with Radius itself (it was checked on x86_64 Linux
   against a stand-in gateway), and a run on macOS.

The page and a server with no sign-in were checked on x86_64 Linux: opening
the home page, a workspace and the provider list made no request to another
host, from the browser or the server.

While a signed-in provider is in use, the server fetches its model list from
`pi.dev` every four hours (data, not code). `PI_ROAM_MODEL_CATALOG` names
another origin.

## Usage

System module (NixOS `xn4n.nixosModules.pi-roam`, nix-darwin
`xn4n.darwinModules.pi-roam`): installs `pkgs.xn4n.pi-roam` and its device
policy.

```nix
programs.pi-roam = {
  enable = true;
  # allowPluginSources = [ { npm = "@example/*"; } ]; # default [ ]: none
  # policy.plugins.ownFolder = false;
};
```

Home Manager (`xn4n.homeManagerModules.pi-roam`): the Pi's `pi.json` and,
optionally, the server as a user service.

```nix
programs.pi-roam = {
  enable = true;
  settings.port = 4800;
};
services.pi-roam = {
  enable = true;
  # environmentFile = "/home/alice/.config/pi-roam.env";
  # agent.enable = false; # default true: the Radius agent, see below
};
```

With the service, `pi-roam status` and the plugin commands talk to it; restart
it with `systemctl --user restart pi-roam` rather than `pi-roam restart`. The
sign-in link is in the service's log (`journalctl --user -u pi-roam`, or
`~/Library/Logs/pi-roam.log`).

### Radius agent

With `services.pi-roam.enable`, the user service `pi-roam-agent` runs
`pi-env agent` from the package, with the restart settings of upstream's own.
The agent lets the Radius account's other Pis run commands on the device as
the user; on a device that is not enrolled it only waits.
`services.pi-roam.agent.enable = false` leaves the agent to `pi-env install`.

- **Enrolling stays in the app** (Global → Radius, "Add this device to
  Radius"): its one-time code and tokens are secrets and don't belong in the
  store. The service waits for the enrollment, and again once the device is
  removed.
- **A device enrolled before** this service ran has pi-env's own service
  (`~/.config/systemd/user/pi-env.service`, or
  `~/Library/LaunchAgents/dev.pi.env.plist`). While that file exists, that
  service keeps running the agent, and `pi-roam-agent` waits and names the file
  in its log. To switch, remove the device from Radius in the app, restart the
  `pi-roam` service, then add the device again.
- **The app's note** after adding the device, to start the agent with `nohup`,
  doesn't apply: the service starts it.
- **After logout**, Linux keeps user services running only with lingering
  (`loginctl enable-linger`, or `users.users.<name>.linger` on NixOS), which
  `pi-env install` would otherwise turn on.

## Updates and telemetry

There is no self-update; versions come from this flake. The Home Manager module
sets `plugins.updateChecks` to `false`; `settings.plugins.updateChecks = true`
turns it back on.

What Pi Roam downloads while it runs: `pi-roam plugin install` fetches plugin
code from npm, git or a folder, and `plugin update` replaces it. Only device
policy (a root-owned `pi.json`) restricts plugin sources: the NixOS and
nix-darwin modules admit none by default, and without them (`nix run`, a
profile, Home Manager alone) nothing does.

## Maintenance

Recheck on a bump: device policy's paths and keys (`dist/src/config/`), that
`allowSources: []` still refuses `plugin install`, and new outbound requests.
For the Radius agent: that `plugins/radius/agent-cli.ts` is still the only
place that runs `pi-env install`, and pi-env's data folder, service names and
unit (`docs/agent.md` in `@earendil-works/pi-env`).

```sh
pkgs/pi-roam/update.sh
nix build --dry-run .#pi-roam
nix build .#pi-roam
```

`update.sh` reads `https://dl.earendil.com/pi-roam/stable/manifest.json`
(format 2), prefetches each archive through `scripts/update-lib.sh`, checks
its SHA-256 against the manifest, and rewrites `hashes.json`.

### Sources

- https://pi.dev/download
- https://pi.dev/roam/install.sh
- https://dl.earendil.com/pi-roam/stable/manifest.json
- https://github.com/earendil-works/pi/tree/stable/apps/roam
