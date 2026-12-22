# Pi Roam

[Pi Roam](https://pi.dev/download) server and CLI (`pi-roam`), assembled from
the upstream stable channel release archives:

- `pi-roam` (JavaScript server bundle and plugins)
- `node` (Node.js 26 and `esbuild`, as required by upstream's `engines.node >= 26.15.1`)
- `pi-env` (the machine agent daemon binary)

The layout under `$out/lib/pi-roam` mirrors the upstream installer layout so
`bin/pi-roam` resolves its bundled `node/bin/node`, `node/bin/esbuild`, and
`pi-env/pi-env-<platform>-<arch>/pi-env` without running the upstream shell
installer. On Linux, `node` is patched with `patchelf` setting `rpath` before
the interpreter (for huge-page alignment).

**How it's installed:** prebuilt upstream archives pinned by SRI SHA-256 hash;
nothing compiles.

## Not fully Nix-controlled

Concerns macOS and Linux.

1. **What escapes Nix:**
   - `pi-roam plugin install` fetches plugin code from npm, git or a folder,
     and `plugin update` replaces it. Without the NixOS or nix-darwin module
     (`nix run`, a profile, Home Manager alone) nothing stops this.
   - Enrolling the device with Radius (from the app) copies the bundled
     `pi-env` into the user's data directory and runs it there as a user
     service. The server installs its own build over that copy only when it
     is newer, so a flake rollback or removing the package leaves the copy in
     place. No download of `pi-env` was found, and before enrolment there is
     no copy and no service.
2. **Why:** only device policy (a root-owned `pi.json`) restricts plugin
   sources, and `pi-env install` keeps a newer installed binary unless it is
   given `--force`.
3. **What the package and modules do:** the NixOS and nix-darwin modules admit
   no plugin source by default; the Home Manager module turns the daily source
   update check off. Nothing manages the Radius agent. No update of Pi Roam
   itself or telemetry exporter was found, and an idle server with no sign-in
   made no outbound connection.
4. **What would close the gap:** leaving the device unenrolled avoids the
   agent copy; an upstream switch to run the agent from the installed package
   would remove it. To audit on a bump: traffic after a provider or Radius
   sign-in, the Radius agent on a running system, and a run on macOS.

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
};
```

With the service, `pi-roam status` and the plugin commands talk to it; restart
it with `systemctl --user restart pi-roam` rather than `pi-roam restart`. The
sign-in link is in the service's log (`journalctl --user -u pi-roam`, or
`~/Library/Logs/pi-roam.log`).

Supported platforms: Apple Silicon macOS (`aarch64-darwin`), Linux ARM64
(`aarch64-linux`) and Linux x86_64 (`x86_64-linux`). The macOS desktop app
(`apps/roam-mac`) is not packaged here.

## Updates and telemetry

There is no self-update; versions come from this flake. The Home Manager module
sets `plugins.updateChecks` to `false`; `settings.plugins.updateChecks = true`
turns it back on.

## Maintenance

Recheck on a bump: device policy's paths and keys (`dist/src/config/`), that
`allowSources: []` still refuses `plugin install`, and new outbound requests.


```sh
pkgs/pi-roam/update.sh
nix build --dry-run .#pi-roam
nix build .#pi-roam
```

`update.sh` reads `https://dl.earendil.com/pi-roam/stable/manifest.json`
(format 2), prefetches each archive through `scripts/update-lib.sh`, checks
its SHA-256 against the manifest, and rewrites `hashes.json`.

## Sources

- https://pi.dev/download
- https://pi.dev/roam/install.sh
- https://dl.earendil.com/pi-roam/stable/manifest.json
- https://github.com/earendil-works/pi/tree/stable/apps/roam
