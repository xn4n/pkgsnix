# hermes-agent

[Hermes Agent](https://github.com/NousResearch/hermes-agent) pinned to the
same stable release as upstream's Tier 1 install (`install.sh`,
`hermes update`): the latest `vX.Y.Z` GitHub release, never a draft,
prerelease, rc or canary, at the tag's commit.

The package does not build Hermes itself. `package.nix` calls upstream's own
flake at the pinned commit with `builtins.getFlake`, so the build uses
upstream's `flake.lock` and nixpkgs, and the result does not depend on this
repo's or the consumer's nixpkgs (the overlay gives the same store path).

- Variant: `minimal` plus the dependency groups `telegram` and `mcp`. Cron
  needs no group: croniter is core, and the empty `cron` extra is missing
  from `uv.lock`, so uv2nix rejects it. Only groups listed under
  `optional-dependencies` of `hermes-agent` in `uv.lock` work. Upstream
  always adds the `all` extra (cron, pty, mcp, uvloop, sms, acp, google, web,
  youtube), so `mcp` is already in it; it is listed to keep it if `all`
  changes.
- Python dependencies come from upstream's `uv.lock`, so their versions are
  exactly what the Tier 1 install gets. llm-agents.nix's `hermes-agent`
  instead uses nixpkgs' Python packages with a few overrides and ships every
  messaging extra (Discord, Slack, Matrix, ...); this package has Telegram
  only.
- Installs the agent CLI, not the standalone Hermes Desktop application.
  Upstream's minimal derivation still includes terminal UI and web assets;
  no Electron runtime is in the checked CLI closure.
- `version` is set from `hashes.json`; upstream's Nix package otherwise
  reports `0.0.0`.
- `meta.platforms` is `x86_64-linux` only, so other CI runners skip the build
  and the Cachix cache only holds its x86_64-linux closure.

**Systems:** `x86_64-linux`.

**How it's installed:** built by upstream's own Nix flake, which compiles
it. CI builds it for `x86_64-linux` and pushes it to `nan.cachix.org`, so a
configuration with that cache downloads it instead (see Usage).

## Usage

Two modules, both upstream's from the pinned commit with
`services.hermes-agent.package` defaulting to this flake's package. All
options are upstream's; see `nix/moduleCommon.nix`, `nix/homeManagerModules.nix`
and `nix/nixosModules.nix` in the pinned source.

| Module | Runs as | `HERMES_HOME` |
|---|---|---|
| `homeManagerModules.hermes-agent` | the user, systemd user services, config editable from the CLI | `~/.hermes` (like upstream's `install.sh`) |
| `nixosModules.hermes-agent` | system user `hermes`, hardened system service | `/var/lib/hermes/.hermes` |

Either way, use the input without `inputs.nixpkgs.follows`; Hermes is built
from upstream's nixpkgs anyway, and keeping the lock as is lets the host fetch
it from `nan.cachix.org` instead of compiling it. Add the cache in the
NixOS config (a Home Manager user can't add trusted substituters):

The cache advertises the following public signing keys (including its
upstream caches). Recheck them with `cachix use nan` if they change:

```nix
nix.settings = {
  extra-substituters = [ "https://nan.cachix.org" ];
  extra-trusted-public-keys = [
    "nan.cachix.org-1:6E0Dkeoj0cAaOn3/b+Uut9WyoIYcfqPJEUmwNxnmHRI="
    "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
    "devenv.cachix.org-1:w1cLUi8dv3hnoSPGAuibQv+f9TZLr6cv/Hm9XgU50cw="
  ];
};
```

### As the user, like install.sh (Home Manager)

```nix
{
  # NixOS: systemd stops user services at logout without linger.
  users.users.alice.linger = true;

  home-manager.users.alice = {
    imports = [ inputs.xn4n.homeManagerModules.hermes-agent ];

    programs.hermes-agent.enable = true; # `hermes` on PATH, HERMES_HOME exported
    services.hermes-agent = {
      enable = true;
      gateway.enable = true; # the messaging gateway
    };
  };
}
```

Then set it up as after install.sh: `hermes setup`, `hermes model`, keys in
`~/.hermes/.env`. What matches a normal Linux install:

- Runs as the user, `HERMES_HOME=~/.hermes`, working directory `~`.
- The CLI may change the config (`nixManagesConfig = false`, the default):
  this module deletes the `.managed` marker that upstream's activation writes
  and runs the services with `HERMES_MANAGED=false`.
- The gateway (and the backend, if `backend.mode` is set) runs as a systemd
  user service with the user's PATH (`~/.local/bin`, their Nix profiles,
  `/run/current-system/sw/bin`) after Hermes' own tools, like the unit
  `hermes gateway install` writes.
- The gateway unit also has the rest of that unit (in both modes):
  `HERMES_SUPERVISED_CHILD=1`, exit 75 as a requested restart and 78 as a
  fatal config error, the planned-stop mark on `ExecStop` (a `systemctl
  stop` or a switch no longer leaves the unit failed), the cgroup cleanup on
  `ExecStopPost`, `ExecReload` (SIGUSR1) and `TimeoutStopSec=70`.

What differs:

- Updates come from Nix (`nix flake update xn4n` and a rebuild), not
  `hermes update`; the services restart on the new version after the switch.
- With `gateway.enable` the unit is `hermes-agent`, which Hermes' CLI does
  not know: `hermes gateway status` reports "Running manually". Use
  `hermesGatewayUnit` (below) for the Tier 1 unit.
- The local browser does not auto-install Chromium. Set
  `browser.executable_path` to a Chromium executable from Nix, for example:

  ```nix
  services.hermes-agent.settings.browser.executable_path =
    lib.getExe pkgs.chromium;
  ```

  Helium works less well here: each session starts with a fresh profile, and
  its bundled uBlock Origin aborts the first page load while it starts, so the
  tab stays on `about:blank` until the page is opened again.

- Each switch merges `settings` (and `terminal.cwd` from `workingDirectory`)
  into `config.yaml`; other keys set with the CLI stay. `.env` is only
  touched when `environment` or `environmentFiles` is set.

Hermes does not check for releases from the CLI or gateway. Check for and
apply upgrades through the Nix flake instead. To add optional Python
integrations, set `services.hermes-agent.extraDependencyGroups` and rebuild.

Set `services.hermes-agent.nixManagesConfig = true` for upstream's managed
mode instead: the CLI refuses config changes, and the services see only
Hermes, bash, coreutils, git and `extraPackages`.

For a gateway reachable from chat, prefer managed mode. Unmanaged, the agent
runs as the user and can edit `~/.hermes/config.yaml`, its allowlists included, and
Nix only merges `settings` back in at the next switch. Managed, its config is
what `settings` says.

#### The Tier 1 gateway unit (Linux)

```nix
services.hermes-agent = {
  gateway.enable = false;
  hermesGatewayUnit.enable = true;
  # Optional, not for secrets (the drop-in is in the store):
  hermesGatewayUnit.environment.AGENT_BROWSER_EXECUTABLE_PATH = "${pkgs.chromium}/bin/chromium";
};
```

The gateway then runs as Hermes' own user unit `hermes-gateway`, the one
`hermes gateway install` writes after install.sh, so `hermes gateway
status`, `start`, `stop`, `restart` and `uninstall` manage it. That unit is
Hermes' file in `~/.config/systemd/user`, not a store link: Hermes compares it
with what it would generate and rewrites it when they differ.

- Hermes' unit starts the store's Python without the package's wrapper (no
  bundled skills, locales or node, only FHS dirs on PATH). The drop-in
  `hermes-gateway.service.d/10-nix.conf` replaces `ExecStart` with
  `<package>/bin/hermes gateway run` and sets `PATH`, `HERMES_MANAGED=false`
  and `hermesGatewayUnit.environment`.
- Each switch, after the user units are reloaded: `hermes gateway install
  --start-now --start-on-login` if the unit is missing. Otherwise, when the
  package, the drop-in, `settings`, `environment` or `environmentFiles`
  changed (Hermes reads config.yaml and .env only at start), it starts
  `hermes-gateway-refresh`, which runs `hermes gateway restart` (that also
  refreshes the unit's store paths). Hermes refuses that while chat turns,
  cron jobs or delegations are live, so the refresh retries every minute
  until the gateway is idle: a switch never interrupts a conversation and
  never fails because of one (`journalctl --user -u hermes-gateway-refresh`).
  A stopped gateway stays stopped; its unit is refreshed on the next
  `hermes gateway start`. `~/.hermes/.nix-gateway-unit` links to the stamp
  last applied.
- Needs `nixManagesConfig = false`: managed mode refuses `hermes gateway
  install`.

### As a system service (NixOS)

```nix
{
  imports = [ inputs.xn4n.nixosModules.hermes-agent ];

  services.hermes-agent = {
    enable = true;
    environmentFiles = [ config.sops.secrets."hermes-env".path ];
    addToSystemPackages = true;
    extraPackages = with pkgs; [ jq ]; # tools the agent may run
  };
}
```

### Computer use with this flake's cua-driver (Linux)

`services.hermes-agent.cuaDriver.enable = true` (both modules) points Hermes'
`computer_use` tool at the [cua-driver](../cua-driver) package through
`HERMES_CUA_DRIVER_CMD`, instead of the driver `hermes computer-use install`
downloads into `~/.hermes`. Off by default.

### Keep the cache hit

Do not set `services.hermes-agent.extraDependencyGroups` or
`extraPythonPackages`: either changes the derivation, so the host builds it
locally instead of using the cache. Add groups to `package.nix` here instead.
Tools for the agent go in `extraPackages`, which leaves the package untouched.

## Outputs

- `packages.x86_64-linux.hermes-agent`
- `pkgs.xn4n.hermes-agent` through `overlays.default`
- `nixosModules.hermes-agent`
- `homeManagerModules.hermes-agent`

## Updates and telemetry

Updates come from this flake. The package turns off Hermes' version checks
(`nix-runtime-policy.patch`), and `hermes update` refuses on an install from
the Nix store and points to Nix. Upstream disables metrics collection and
upload by default; providing model or tool credentials does not enable those
settings.

The package also keeps most add-ons on Nix. It refuses automatic runtime-tool
installs, plugin installation and updates, Skills Hub downloads and updates,
automatic LSP installation and the unpackaged WhatsApp Web bridge. Directory
plugins are loaded only from Nix store symlinks, such as those installed by
`services.hermes-agent.extraPlugins`, and the local browser only accepts a
Nix-store executable. Built-in and user-authored skills still work; add
language servers with Nix. Local profiles, memory, and existing plugin files
are not deleted.

What can still be downloaded while it runs: files of other optional
integrations, such as local models and voices, which have not been audited one
by one, and whatever an explicitly configured MCP command such as `npx`
fetches. Use a Nix-provided executable for local MCP servers. The package does
not sandbox commands executed by the agent or by MCP servers.

## Maintenance

`update.sh` reads the release GitHub marks latest, resolves the annotated
tag to its commit and writes `{ version, rev, narHash }` to `hashes.json`.
`update.yml` then builds it on x86_64 Linux and proposes
`Update hermes-agent to vX.Y.Z` on `update/hermes-agent`, which `check.yml`
merges once every system passes; `cache.yml` then pushes its runtime closure
to Cachix. A failed build drops the bump and `main` stays on the previous
release. Only the packages in `ci/cached-packages.sh` go to the cache. Run `update.sh` by hand for a manual bump.

On a bump, check:

- The `hermes-agent-cli` check runs the CLI and gateway help, imports the
  Telegram, MCP, and scheduler dependencies, and rejects Desktop/Electron in
  the runtime closure. It also verifies that runtime installation, upstream
  checks, `hermes update` and a non-Nix browser executable are refused.
- `hermes --version` shows the new version, not `0.0.0` (upstream may change
  the `version` argument of `nix/hermes-agent.nix`).
- The groups still exist in upstream's `uv.lock`.
- The module options a configuration sets still exist; build such a
  configuration's `toplevel` before updating its lock.
