# Layout

What goes where, by what a file is for. Each row says what a file is for;
the file's own header comment says how it works.

## Folders

- `pkgs/<name>/` holds everything of one package. The files a family of
  packages shares sit in one of them (`pkgs/microsoft-office` for the Office
  apps). Nothing else goes under `pkgs/`.
- What packages of different families share goes in a top-level folder
  named after what it holds, and a new kind gets a folder of its own:
  - `verify/`: checks that a download is upstream's (Apple code and
    installer signatures against the pinned Apple root CA) and that an
    installed app is the pinned one.
  - `lib/`: Nix functions and values the packages and modules share.
  - `modules/`: modules that belong to no one package (`modules/README.md`).
  - `scripts/`: tools the packages' `update.sh` scripts use, and the npm
    advisory check.
  - `templates/`: the format of the packages' READMEs.
  - `checks/`: the flake's own checks that belong to no one package or
    folder: the module evaluations and the lint.
  - `ci/`: the CI and update machinery the workflows run, which no package
    reads.

Nix rebuilds a derivation when a file it references changes, wherever the
file lives, so a change in `verify/`, `lib/` or `scripts/` rebuilds only the
packages that read it. A change in `ci/`, `.github/actions/` or `check.yml`
makes CI build every check on every system, once (`ci/check-plan.sh`).

Every workflow job that runs Nix sets it up with `.github/actions/nix`:
Determinate Nix with its installer diagnostics off and its telemetry off
(`DETSYS_IDS_TELEMETRY=disabled`, `NIX_SENTRY_ENDPOINT=""`) for the daemon
and every later step, as the module checks assume.

## Files

### Flake

| Path | Role |
|---|---|
| `flake.nix` | The outputs. Discovers `pkgs/*/package.nix` and the module files and builds all packages in one `makeScope`, so they can depend on each other by argument name. Filters `packages.<system>` by `meta.platforms`, except `fixedPlatforms` (packages that fetch another flake when evaluated). Lists the checks; their bodies sit next to what they check. |
| `flake.nix` checks | Every package but the `rolling` (`ghostty-tip`) and `heavy` (the Office apps, which `microsoft-office.yml` builds) ones; `formatting`; the cloudflare-warp tests; `kiri-shell-profiles` on macOS; and on Linux `lint`, `pkg-signature-sync` and the four module evaluations. |
| `flake.nix` inputs | `nixpkgs`, `nix-darwin` and `home-manager` come from FlakeHub (`0.1`, rolling). The last two and `determinate` exist only for the module checks (and `determinate` for the nixos-shell guest); the first two follow `nixpkgs`, `determinate` keeps its own, as upstream recommends. |
| `flake.nix` devShell | `nix develop`: the tools the checks run, from the same nixpkgs. Keep its list in sync when a check starts using another tool. |
| `flake.nix` `lib` | `lib.unfreePackages`: the unfree names the flake's own packages allow (`allowedUnfree`), for an overlay user's `allowUnfreePackages`. |
| `overlays/default.nix` | `pkgs.xn4n.<name>`, built against the consumer's nixpkgs. Also the former names of renamed packages (`aliasesFor` in `flake.nix`), which print a warning. |
| `checks/modules.nix` | The NixOS, nix-darwin and Home Manager (Linux and macOS) configurations the module checks evaluate, with every module of a kind imported and enabled, on a system running Determinate Nix. |
| `checks/lint.nix` | shellcheck over the shell scripts, actionlint over the workflows. |
| `.github/actionlint.yaml` | Temporary, path-specific exceptions for the documented concurrency queue key missing from actionlint 1.7.12. |

### Packages

| Path | Role |
|---|---|
| `pkgs/<name>/package.nix` | The derivation. Prebuilt binaries read `version` and hashes from `hashes.json`. |
| `pkgs/<name>/hashes.json` | `{ "version": ..., "hashes": { "<key>": "sha256-..." } }`, written by `update.sh`; keys are what the package looks up (usually the system). `hermes-agent` pins an upstream flake as `{ version, rev, narHash }` instead; `rex-server` adds its upstream flake's release URL and hash (`flake`). |
| `pkgs/<name>/update.sh` | Optional. Bumps `hashes.json` to the latest upstream release; no-op when current. Sources `scripts/update-lib.sh` (or runs an `update.py` beside it). Run by `update.yml`. |
| `pkgs/<name>/module.nix` | Optional. `self: { config, ... }: { ... }`, exported as both `darwinModules.<name>` and `nixosModules.<name>`. |
| `pkgs/<name>/nixos-module.nix`, `darwin-module.nix` | The same, exported only to `nixosModules` or `darwinModules`. |
| `pkgs/<name>/home-module.nix` | The same, exported as `homeManagerModules.<name>`. |
| `pkgs/<name>/checks.nix`, `tests.nix` | Optional. Checks of the package beyond its build (`cloudflare-warp`, `kiri`), wired up in `flake.nix`. |
| `pkgs/<name>/security-overrides.json` | Optional. npm packages lifted to their first patched release on top of the lock (`pi`, `deepseek-harness`), applied and pruned by `npm_security_overrides`. |
| `pkgs/<name>/*.asc` | Optional. An upstream release signing key, pinned by fingerprint in `update.sh` (`claude-code`). |
| `pkgs/<name>/*.mobileconfig` | Optional. A macOS configuration profile for a setting the app reads only from managed preferences (`claude-desktop`). |
| `pkgs/<name>/upstream.nix` | Optional. Upstream's own Nix flake at the pinned release, fetched for the package's modules to import (`rex-server`, for `modules/rex/`). |
| `pkgs/<name>/README.md` | In the format of `templates/package-README.md`: what the package installs, its options, what it turns off, gotchas and what to recheck on a bump. An `unpinned` package also has an `Unpinned` section. |
| `pkgs/README.md` | The package table, one row per package, in alphabetical order, with its `pinned` status on macOS and on Linux (`pinned`, `pinned (module)`, `unpinned` or `–` when not available) and the module kinds it ships. |
| `pkgs/brew/` | Homebrew at a pinned release, patched in its source (no update, analytics or Portable Ruby download; Nix's Ruby), and `darwinModules.brew`, which links it and the pinned taps into `/opt/homebrew`. `hashes.json` holds the source's hash as `hashes.src`. |
| `pkgs/nixos-shell/vm.nix` | The NixOS guest's configuration, imported by `nixosConfigurations.nixos-shell`; not exported as a module. |
| `pkgs/microsoft-office/builder.nix`, `update-lib.sh` | The builder and update helpers the Office apps share: the installer's signature checked, the app and its licensing helper extracted, the version taken from the signed `Distribution`. |
| `pkgs/google-drive/apfs-cat.py` | Copies a file out of an APFS image (Google Drive's dmg), which `undmg` and 7-Zip can't read. |
| `pkgs/cloudflare-warp/apply-exclusions.sh`, `tests.py` | WARP split-tunnel exclusion reconciliation, and its offline mock-CLI tests. |

### Shared files

| Path | Role |
|---|---|
| `verify/check-app.py` | Install check for a macOS app bundle: executable present, version (and optionally build and architecture) the pinned ones. |
| `verify/codesign-check.py`, `apple-root-ca.pem` | Checks Apple code signatures without macOS: every slice intact and signed by the given team's Developer ID chaining to Apple's root CA (pinned by fingerprint), and for a bundle its whole seal. CI runs the signature check in each macOS package's install check, not again on Linux. |
| `verify/pkg-signature-check.py`, `office-pkg-signature-check.py` | Checks a macOS installer package without macOS: signed by the team's Developer ID Installer certificate, every file matching its recorded checksum. The Office apps keep their own copy so other changes don't rebuild them; `pkg-signature-sync.nix` fails when the two differ between their `shared verification` markers. |
| `lib/app-copy-launcher.nix`, `.sh` | The command for an executable inside a macOS app bundle: runs Home Manager's or nix-darwin's copy when it is this build, else the store's. |
| `lib/read-only-app-copies.nix` | Keeps apps in Home Manager's copy folder read-only between activations. |
| `lib/hardening.nix` | The systemd sandboxing the opt-in `hardening.enable` options share. |
| `modules/overlay.nix` | `darwinModules.default` and `nixosModules.default`: the overlay, with `lib.unfreePackages` allowed. |
| `modules/rex/` | `homeManagerModules.rex` and `nixosModules.rex`, for `rex-app` and `rex-server`: upstream's modules with this flake's packages (`packages.nix`), and their check. |
| `modules/read-only-apps.nix` | `homeManagerModules.read-only-apps`: `targets.darwin.copyApps.readOnly`. |
| `scripts/update-lib.sh` | `update.sh` helpers: `check_version`, `gh_latest`, `skip_if_current`, `prefetch` (against upstream's sha256 and GitHub's digest), `write_hashes`, `npm_security_overrides`. |
| `scripts/macos-app-release.py` | Picks the newest stable ChatGPT, Rex or WhatsApp build from their Sparkle feeds. |
| `scripts/npm-advisories.py` | Checks the npm locks under `pkgs/` against OSV's advisories; fails when one needs an entry in `security-overrides.json`. |
| `templates/package-README.md` | The format every `pkgs/<name>/README.md` follows, to copy for a new package. |

### CI

| Path | Role |
|---|---|
| `.github/actions/nix/action.yml` | Sets Nix up for a job (see above); with `cachix: true` also pulls from nan.cachix.org. |
| `.github/workflows/check.yml` | Pull requests and Run workflow. `plan` picks, per system, the checks whose derivation passed in no recent successful run (`ci/check-plan.sh`); macOS ARM64 and the nonempty Linux matrix build independently in parallel; `macos-circleci` builds the macOS checks on CircleCI instead when GitHub has no runner for them; `quality` checks lint and formatting once on x86_64-linux; `Validate all systems` accepts only successful jobs or intentionally empty platform plans; `merge` lands a dispatched `update/<name>` branch (`ci/merge-update.sh`); desktop updates also run the one-way macOS coexistence smoke check. |
| `.circleci/config.yml`, `ci/circleci-macos.sh`, `ci/circleci-install-nix.sh` | The macOS fallback of `check.yml`: the pipeline, the script that starts it and waits, and its Nix setup, whose installer version and hash follow `.github/actions/nix` by hand. Off until the repository has the variables `CIRCLECI_PROJECT` (the project slug) and `CIRCLECI_DEFINITION` (the pipeline definition's id) and the secret `CIRCLECI_TOKEN` (a personal API token with write access, which expires after a year at most). |
| `.github/workflows/rerun-macos.yml` | After a failed Check or Update run: reruns it, at most twice, when its only failures are macOS jobs that found no runner. |
| `.github/workflows/update.yml` | Scheduled: `ci/update-all.sh` on Linux and macOS independently from the same event SHA. Every update is an `update/<name>` pull request; `check.yml` queues publication of checked heads to `main`; `ON_REQUEST` (the Office apps) only when named; nixpkgs weekly, always as a pull request. |
| `.github/workflows/advisories.yml` | Daily: `scripts/npm-advisories.py` on Linux. Fails only when a fix within the major version exists. |
| `.github/workflows/cache.yml` | From `main` only: pushes the packages of `ci/cached-packages.sh` that nan.cachix.org lacks, and the NixOS shell guest and launcher, then boots the guest (`ci/nixos-shell-smoke.exp`). |
| `.github/workflows/flakehub.yml` | From `main` only: publishes the flake to FlakeHub as `xn4n/pkgsnix`, a rolling release (`0.1.<commit count>`). Started by a push to `main`, and by `ci/merge-update.sh` after it lands an update. |
| `.github/workflows/microsoft-office.yml` | On request (a `build-office` label or Run workflow): builds the Office apps that differ from `main` on macOS, one at a time. |
| `.github/workflows/pullfrog.yml` | Run workflow only: runs the Pullfrog agent action on a given prompt. |
| `.github/dependabot.yml` | Weekly bumps of the pinned actions, once a release is a week old. |
| `ci/update-all.sh` | Runs the `update.sh` scripts of one system, builds each update before it lands, bumps nixpkgs weekly. |
| `ci/check-plan.sh`, `changed-checks.sh`, `build-checks.sh` | Plan, identify and build checks whose derivation differs from those of earlier successful runs. |
| `ci/merge-update.sh`, `drop-approval-runs.sh` | Publishes a checked update with a non-forced fast-forward in the shared merge queue (or rebases it onto `main` and checks it again), starting `cache.yml` and `flakehub.yml` after a merge, and deletes the runs GitHub holds for approval on it. |
| `ci/cached-packages.sh`, `cache-plan.sh` | The packages pushed to nan.cachix.org (`hermes-agent`, `llama`), and those it lacks. |
| `ci/determinate-telemetry-off.sh` | Turns the Nix daemon's telemetry off and checks it is. |
| `ci/nixos-shell-smoke.exp` | Boots the cached guest and checks it. |
| `ci/rex-macos-smoke.sh` | Smoke test of the Rex CLI and its bundled server on macOS, when `rex-app` is among the checks built. |

### Docs

| Path | Role |
|---|---|
| `README.md` | What the flake is and how to use it. |
| `SECURITY.md` | How to report a vulnerability, and the trust model. Keep it in sync with the workflows, `ci/`, `verify/`, `lib/`, `scripts/` and the modules. |
| `AGENTS.md`, `CLAUDE.md` | Guidance for coding agents; `CLAUDE.md` only imports `AGENTS.md`. |
| `.claude/settings.json` | Claude Code's project settings: allows its cloud sessions to attach another GitHub repository (`add_repo`) without a permission prompt, to read the upstream sources a package fetches. |
