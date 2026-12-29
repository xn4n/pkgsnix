# Security

This is a personal flake, maintained on a best-effort basis. It repackages
other people's software. Read this before relying on it, especially for the
packages that run as system services.

## Reporting a vulnerability

Report it privately through GitHub: **Security → Report a vulnerability** on
this repository. Don't open a public issue for it.

Report here:

- the Nix code, modules and scripts in this repository (`flake.nix`,
  `pkgs/*/package.nix`, `*module.nix`, `update.sh`, `verify/`, `lib/`,
  `scripts/`, `checks/`, `ci/`);
- the workflows and the action in `.github/`;
- a pinned hash or URL that downloads something other than upstream's
  official release.

A vulnerability in a packaged program goes to its upstream project, linked
from each package's `meta.homepage`. Report it here too if this flake makes
it worse, for example by exposing it in a module.

Expect an answer within a week or so. Only the latest commit on `main` gets
fixes; there are no release branches.

## Trust model

### What is installed

- **Prebuilt upstream binaries.** Almost every package installs upstream's
  official release as published (GitHub releases, npm, vendor download
  servers). Nothing is audited here, and nothing is patched beyond what
  running from the Nix store needs.
- **Dependencies follow upstream's lock.** A package assembled from
  upstream's own lockfile installs exactly what that lock names, advisories
  included; they close when upstream ships a new lock and the next update
  picks it up. The npm packages (`pi`, `deepseek-harness`) are the
  exception: `security-overrides.json` lifts a vulnerable dependency to its
  first patched release within the same major version, changing nothing
  else in the lock, and the update drops each override once upstream's own
  pins reach it. `advisories.yml` checks the locks against OSV daily and
  fails when such an override is missing.
- **Rolling builds.** `ghostty-tip` follows upstream builds that are
  replaced in place; its pin only downloads until the next build.

### What the checks prove

`hashes.json` proves a download is the one fetched when the update ran, not
that it is safe. Where upstream publishes more, the update checks it too,
before the update lands:

- **Versions.** Every upstream version must match a strict pattern
  (`check_version` in `scripts/update-lib.sh`, or `re.fullmatch` in an
  `update.py`) before it reaches a URL, `hashes.json` or a commit message.
- **Checksums.** Downloads must match the checksums upstream lists beside
  them: checksum files, package indexes, update manifests, Google's update
  server for Chrome and Google Drive. GitHub release assets must match the
  digest GitHub recorded at upload; npm packages are pinned by the
  registry's integrity hash.
- **Signed checksum lists.** Node's `SHASUMS256.txt` must be signed by a
  Node release key, Firefox's `SHA256SUMS` by Mozilla's release key, and
  Claude Code's release manifest by the release key kept in
  `pkgs/claude-code`.
- **Apple code signatures** (`verify/codesign-check.py`), in the macOS install
  check before an update lands: Claude Code's macOS
  binary, and the whole app bundles of Claude Desktop, Google Chrome, Google
  Drive, Firefox, Helium, Herdr, Kiri, Anoa, Santa, Tinycast, UTM
  and WhatsApp, must carry an intact Developer ID signature of their vendor's
  team chaining to Apple's root CA, a bundle's seal covering every file in it.
  Dual-platform packages with this check use a PR so the Linux updater
  cannot land them before macOS CI passes. Telegram Desktop, Rex and
  cloudflared use native `codesign` to check the signature and the expected
  Developer ID team; Zed uses it to check that the bundle's signature is
  intact, not whose it is.
- **Installer signatures** (`verify/pkg-signature-check.py`,
  `verify/office-pkg-signature-check.py`): Microsoft publishes no checksum
  of its Office installers, so each installer's table of contents must be
  signed by Microsoft's Developer ID Installer certificate chaining to
  Apple's root CA, and every file in it must match the checksum recorded
  there, before an update lands and in every build. The Office app bundles
  inside are not checked on Linux (a ~1.4 GB download each). Google Drive's
  installer is checked the same way, with Google's team, and Cloudflare
  WARP's macOS installer, with Cloudflare's, in every build.

### How updates land

- **Through a pull request.** All package updates are proposed on separate
  branches by independent platform updaters. Check builds affected systems,
  then queues a non-forced fast-forward of the exact checked commit to main.
  A stale head is rebased and checked again. ChatGPT updates add a macOS
  coexistence smoke check against the current Codex package; this does
  not prove authenticated GUI or protocol compatibility.
- **Only when asked** for the packages in `ON_REQUEST` (the Office apps).
- **nixpkgs weekly,** as a pull request, with the nix-darwin, Home Manager
  and Determinate inputs; those three only evaluate the modules in `checks`
  and are in no package or module. nixpkgs, nix-darwin and Home Manager come
  from FlakeHub.

### What CI rebuilds

CI evaluates every system's checks on a Linux runner and rebuilds, on each
system's runner, those whose derivation differs from every baseline: the
newest successful Check runs of this repository (never a fork's) among the
commit's ancestors, on its branch and on `main`. A derivation that passed in
one of them reuses its result, also after a rebase or a squash merge. Only runs with the same check machinery (`check.yml`,
`.circleci/`, `.github/actions/`, `ci/`) count, so the first run after a
change to it rebuilds every check on every system; a change to `verify/`, `lib/` or `scripts/` changes the
derivations of the packages that read it.

A pull request is checked at its head, not merged with `main`, so the
checked tree is the one that lands only while the head contains `main`. The
merge job ensures that for update pull requests; other pull requests are
brought up to date before they merge. The publication queue serializes
automated writes, and a normal fast-forward push rejects a concurrent
advance from outside the queue. Repository rules must allow that push.

The heavy Office apps are not in the checks: `microsoft-office.yml` builds
those a pull request changes when it is labeled `build-office`, and the
update workflow builds each bump before it lands. A pull request that
changes them without the label merges unbuilt on macOS.

### Updates and telemetry

Packages run as upstream ships them, except that self-updates, update checks
and telemetry are off wherever the package allows it: through upstream's own
switch, else an undocumented one (which may stop working on a bump), else a
guard that refuses the update command. Update checks and telemetry are only
defaults, which the user's own config can set back. An updater built into a
signed app bundle can only be turned off in the app. Each package's README
says what is off and how.

On macOS, `homeManagerModules.read-only-apps` keeps Home Manager's copies of
the apps read-only between activations, so an updater running as the user
can't replace them without an administrator's password. The `zed` command runs
its bundle's executable from such a copy only when its
executable, `Info.plist` and `CodeResources` are byte for byte the store's.

### Binary cache

CI pushes to `nan.cachix.org` only the closures of the packages in
`ci/cached-packages.sh` (`hermes-agent` and `llama`) and the NixOS shell
guest and launcher, built from `main`; builds of pull requests and
`update/<name>` branches never reach it. Trusting that cache means trusting
this repository's CI.

## CI hardening

- Workflows default to a read-only `GITHUB_TOKEN`. Only the update
  workflow's jobs can write (to propose updates and open their pull
  requests), the check workflow's `merge` job (to merge an
  `update/<name>` pull request it built, or rebase it and check it again),
  and the macOS rerun job, which holds `actions: write` only and checks out
  no code.
- No checkout keeps the token: the scripts push through `gh`'s credential
  helper with the token their step gets.
- Secrets and the token reach only the step that uses them (the Cachix push,
  the update script, the merge script), never a whole job.
- The macOS fallback runs the checks on CircleCI, in a job without secrets
  that pushes nothing; trusting a check's result then means trusting
  CircleCI too. The step that starts it holds `CIRCLECI_TOKEN`, a personal
  API token with write access, which reaches every project of its CircleCI
  account.
- The FlakeHub workflow publishes `main` with the job's GitHub OIDC token
  (`id-token: write`); FlakeHub holds no secret
  of this repository. Its action and the `flakehub-push` binary the action
  downloads are pinned to the same upstream commit.
- The Pullfrog workflow, started only by Run workflow, runs a third-party
  agent action with the model provider API keys that are set as secrets and
  its own OIDC token (`id-token: write`).
- Every job has a time limit. `checks.lint` runs shellcheck over the scripts
  and actionlint over the workflows.
- Actions are pinned by commit SHA. Dependabot proposes their bumps once a
  release is a week old, so a compromised release has time to be found and
  pulled first.
- Remaining risk: the update step holds a token that can push to `main`
  while it runs the update scripts, which parse upstream's responses and,
  for Google Drive and the Office apps, check downloaded installers with the
  signature scripts outside the Nix sandbox. A bug in that parsing, fed a
  hostile download, could reach the token. Builds and install checks run in
  the Nix daemon as its build users and never see it.

## Service modules

The service modules run each daemon the way upstream's own installer does,
with the binary in the store, and add a sandbox only where upstream ships
one. On macOS (launchd) there is none.

| Module | Runs as | Sandbox |
|---|---|---|
| `littlesnitch` | upstream's own unit | its capability bounding set and sandbox |
| `hermes-agent` | upstream's NixOS module, its own system user | upstream's hardening |
| `rex` | upstream's NixOS module: a shared server as its own system user `rex`, or a login server as root (PAM) that runs a server per account as that account | none |
| `rayfish` | upstream's unit, root (TUN device, routes, resolver) | none |
| `cloudflare-warp` | upstream's `warp-svc.service` on NixOS, its launchd job on macOS; root (tunnel, routes, DNS) | its capability bounding set only |
| `tailscale` | no module here: nixpkgs' `services.tailscale` with this package's upstream unit; root (TUN device, routes, firewall) | none |
| `microsoft-office` (nix-darwin) | Microsoft's licensing helper, a root LaunchDaemon the apps start over XPC, with upstream's plist; its signature checked against Microsoft's team before install | none |
| `google-drive` (nix-darwin) | the app in `/Applications` with `mount_helper` setuid root, as Google's installer does; no daemon, no Google updater | none |
| `santa` (nix-darwin) | Santa.app in `/Applications`, as its installer does; its system extension (root, Endpoint Security) installs its own launch jobs. Tamper protection keeps the installed copy; an update goes through `santactl install`, which checks it | as upstream ships it |
| `pi-roam` (Home Manager) | `pi-roam server` as a user service, running agents as the user; once the app has added the device to Radius, also the Radius agent, through which the Radius account's other Pis run commands as the user; the NixOS and nix-darwin modules add device policy that admits no plugin source | none |
| `nullclaw`, `1mcp` | upstream's service (nullclaw: a Home Manager user service) | none upstream; `hardening.enable` (off by default) adds one |

`hardening.enable` means no privilege gain (so no `sudo`); nullclaw can then
write only to its `stateDir` (plus `hardening.readWritePaths`), and 1mcp
gets a private `/tmp` and read-only `/usr`, `/boot` and `/etc`. Turn it on
unless the agent has to administer the machine.

Agents (`nullclaw`, `hermes-agent`, `codex`, `opencode`, `pi`) run commands a
model chooses. Restrict who can reach them (e.g. nullclaw's `allow_from`) and
what they may do before enabling them, and do it in Nix: an agent can edit a
config file it can write, so put those limits in nullclaw's `settings`
(merged back in on every start) or run Hermes in managed mode
(`nixManagesConfig = true`).

## Secrets

Nothing in the Nix store is secret: it is world-readable. Options such as
`settings` and `environment` end up in the store, so keep tokens and API
keys in the files the modules read at run time (`environmentFile`, Hermes'
`environmentFiles`, nullclaw's `config.json`), ideally managed by sops-nix or
agenix.

This repository is public. Its code, docs and commits carry no private data:
noreply author emails only, and placeholders such as `alice` and
`example.com` in examples.
