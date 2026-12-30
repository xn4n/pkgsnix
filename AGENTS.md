# AGENTS.md

Guidance for coding agents working in this repo. Keep each package's
README, the package table in `pkgs/README.md` and `README.md` in sync with
behavior. Remote: `xn4n/pkgsnix`.

## READMEs

Prefer a package's own README (`pkgs/<name>/README.md`) to the repository's
`README.md`. Write what concerns a package there, and give the package a
README if it has none. Every one has the format of
`templates/package-README.md`, with the same headings in the same order: the
attribute name as the title; what the package installs, then its
`**Systems:**`, `**License:**` (only where it is unfree or has none) and
`**How it's installed:**` (which way of "What a package installs", and for a
compiled one, where it is cached); `## Unpinned`, only where it applies (see
"Pinned and unpinned"); `## Usage`, opening with a snippet that uses
`pkgs.xn4n.<name>` (the overlay) or the package's module, then the module's
options under `### Options`; any sections of its own;
`## Updates and telemetry`, what it turns off and how to turn it back on;
`## Maintenance`, what `update.sh` follows and checks, and what to recheck on
a bump. What concerns several packages goes in each of their READMEs. `pkgs/README.md` holds only the package table, a
row per package; files and workflows go in `LAYOUT.md`.

`README.md` holds only general information about the flake for the people
who install it: what it is, how to install and use it (its packages, overlay
and module kinds) and how updates work in general. What only concerns work on
the flake (its checks, formatter, dev shell, files and workflows) goes in
`LAYOUT.md` or here. Don't change `README.md` for a package, a schedule or a
workflow; change it only when that general information changes.

## Layout

See `LAYOUT.md`; keep it in sync when adding a kind of file or workflow.
Packages go under `pkgs/`: one package's files in `pkgs/<name>/`, a family's
shared files in one of its packages. What packages of different families share
goes in a top-level folder named after what it holds, never under `pkgs/`:
signature and install checks in `verify/`, Nix functions in `lib/`, the tools
`update.sh` scripts use in `scripts/`, modules
that belong to no one package in `modules/`, the flake's own checks that
belong to no one package or folder in `checks/`. A check of one package or
folder sits with it (`pkgs/<name>/checks.nix`); `flake.nix` only lists the
checks. `ci/` holds the CI and update machinery the workflows run.

## Running installed commands

Use the active installation through `PATH` or the active user or system
profile when running any installed command. Keep the profile path when it
resolves to a store symlink. Use a specific store path when the task requires
an exact artifact, such as testing a build before activation.

## Adding a package

Use upstream's native application binaries for each declared operating system
and CPU architecture, including Apple Silicon on macOS and the matching Linux
architecture. Do not substitute a web wrapper or an emulated binary when an
upstream native release is missing; leave that system unsupported and say so.

1. `pkgs/<name>/package.nix` (+ `hashes.json` and `update.sh` if it tracks
   upstream releases). `update.sh` sources `scripts/update-lib.sh` and passes
   every upstream version through `check_version` (an `update.py` checks it
   against as strict a pattern with `re.fullmatch`). Where upstream publishes
   checksums (a sums file, `.sha256` files, a manifest), check downloads
   against them (`sums`, or `prefetch URL SHA256`); GitHub release assets are
   checked against GitHub's digest by `prefetch` itself. Every package update goes through a pull request. Give the package an install check that runs
   it (`--version`, or `verify/check-app.py` for a macOS app bundle): building
   is not starting.
2. Set `meta.platforms` to the systems it really supports; that's what filters
   `packages.<system>`. If evaluating it fetches another flake, also list it
   in `fixedPlatforms` in `flake.nix`.
3. Add a row, in alphabetical order, to the package table in `pkgs/README.md`,
   and a `pkgs/<name>/README.md` (see "READMEs"). Package-specific notes
   (gotchas, what to recheck on a bump) go in that README or as comments in
   the package's own files, not in this file.
4. `git add` new files; flakes ignore untracked files.

### What a package installs

Nothing compiles on the user's machine. In order of preference:

1. Upstream's own Nix flake, where it compiles nothing (it installs
   upstream's release binaries) or upstream caches what it builds.
2. Upstream's prebuilt release, signed where upstream signs it (a macOS
   app's Developer ID and notarization), as its installer ships it. A flake
   that compiles from source isn't used; take only what it adds to the
   release (modules, data files), as `rex-server` does.
3. Assembled from published artifacts without compiling (`pi`, from npm
   packages).
4. Compiled here only where upstream publishes no usable binary (`llama`,
   and `hermes-agent` through upstream's flake and lock): then the package
   goes in `ci/cached-packages.sh`, so CI pushes it to
   `nan.cachix.org`. That cache holds 5 GB in all; check what a package's
   closure adds before caching it.

### Upstream's own Nix flake

Where upstream ships a Nix flake that compiles nothing, reuse it rather than
rewrite it, and still
expose the package as `pkgs.xn4n.<name>` and its modules under
`<kind>Modules.<name>`. Pin the flake in `hashes.json` by a locked reference
(a commit and `narHash`, or a release's immutable tarball URL and its hash),
never as an input of `flake.nix`: `update.sh` bumps it with the package, and
consumers' lock files don't grow an entry per package.

- A package built from source with upstream's lock (`hermes-agent`): call
  the flake's package through `builtins.getFlake` and list the package in
  `fixedPlatforms`. It builds against upstream's nixpkgs, not the
  consumer's.
- A prebuilt binary (`rex-server`): build it in `package.nix` against the
  consumer's nixpkgs, as upstream's flake does, and take the files the
  release archive lacks from the flake fetched at build time (`fetchzip`).
  Import its modules unchanged, with `self` set to this flake so their
  `package` defaults to this flake's, from the same pin fetched at
  evaluation (`builtins.fetchTarball`, `pkgs/<name>/upstream.nix`).
- `update.sh` cross-checks what the flake pins (versions, URLs, sha256s)
  against upstream's release data, and the README names the flake and what
  of it is used, with what to diff on a bump.

### npm dependencies with an advisory

An npm package assembled from a lock (`pi`, `deepseek-harness`) lifts a
dependency with a published advisory to its first patched release in
`pkgs/<name>/security-overrides.json` (`"<package>": "^<patched>"`), when
that release keeps the major version upstream asks for; `update.sh` applies
the file with `npm_security_overrides`, which also drops an override once
upstream's own pins meet it. A fix that needs a new major version waits for
upstream. `scripts/npm-advisories.py`, which `advisories.yml` runs daily, names
the entries that are missing.

For a macOS profile command that launches an executable inside an app bundle,
use `lib/app-copy-launcher.nix` so it prefers a matching installed copy and
falls back to the packaged bundle. Preserve the launcher’s arguments and
environment. When an app has multiple launch commands, use the same copy
selection policy for each. Keep service entry points and installer-managed
links on the paths their integration requires.

## Modules

Add a module (`module.nix`, `nixos-module.nix`, `darwin-module.nix`, or
`home-module.nix`) only when a package needs declarative state or integration
beyond installing `pkgs.xn4n.<name>`:

1. **Service or daemon:** registers a `systemd` unit or `launchd` daemon/agent
   that upstream's installer sets up.
2. **Fixed placement outside the store:** must link or copy files into a
   required path (such as `/Applications`, `/etc`, or `/opt/homebrew`).
3. **Runtime or update policy:** enforces managed preferences, policies, or
   update-control settings (`checkUpdates`) that a binary wrapper alone cannot
   apply.
4. **Declarative configuration:** manages configuration files or integration
   that would otherwise be edited imperatively.

Do not add a module that only appends the package to `systemPackages` or
`home.packages`, or that duplicates a working module from `nixpkgs` without a
concrete gap (for example, `tailscale` uses `nixpkgs`' `services.tailscale`
with `package` overridden).

Run a package and its service the way upstream's own installer does (recheck
its unit or plist on a bump), with the binary in the store: Nix makes it
declarative, it doesn't change how it behaves. Updates and telemetry go
through Nix instead (next section). Anything else beyond upstream, such as a
sandbox it doesn't ship, is an option that is off by default.

## Pinned and unpinned

A package's `pinned`/`unpinned` status measures whether its deployment follows
the purely functional model described by Eelco Dolstra in
[*The Purely Functional Software Deployment Model* (2006)](https://edolstra.github.io/pubs/phd-thesis.pdf):
immutable artifacts, reproducible outputs, and no hidden state mutation.
This is evaluated separately on each platform the package supports
(`aarch64-darwin` and Linux `x86_64-linux`/`aarch64-linux`) on the default
artifact installed by `pkgs.xn4n.<name>`, together with the package's own
module at its default options where it ships one. An option that has to be
turned on, another flake's module and a step in the README don't count.

A package is `pinned` on a platform only if all three conditions hold without
a manual step by the user:

1. **Version lock:** the program's own code and version change only when the
   flake input or pin changes.
2. **No self-update:** the program performs no self-update and no automatic
   update check.
3. **No mutable overwrite:** nothing in the package can overwrite `/nix/store`
   or a copy managed by Nix (such as `targets.darwin.copyApps` on macOS).

Add-on components that a program downloads for its features (such as plugins,
extensions, language servers, provider SDKs, formatters or media plugins)
don't count, as long as they don't replace the program itself. The package's
README says what it downloads.

Each condition must be enforced by the package or its module (a wrapper, an
environment variable, a policy, a managed setting), without a manual step by
the user. "Turn it off in the app's settings" is a manual step, not control.
Behavior that cannot be switched off (an updater that re-enables itself, an
update path that shares a host or protocol with working features, a
signature that forbids patching) is a gap, even if the package works.

Runtime configuration that the user supplies is not part of this. A program
that, as configured, fetches data (resolver lists, blocklists, feeds) or
writes local logs is doing its job, not escaping Nix, as long as the package
doesn't turn that on by itself and the data never replaces code. A switch for
an update check or self-update that only the program's own configuration
holds is still a gap: those concern the program, not its data.

Build provenance (`fromSource` vs prebuilt binaries) is tracked separately in
`meta.sourceProvenance`, not in `pinned`/`unpinned`.

Telemetry and error reporting are **not** part of the `pinned`/`unpinned` gate.
They are still turned off by default as a privacy preference where a switch
exists (see "Updates and telemetry"), with user configuration taking
precedence.

A half-way package is worse than none: a README that says "off" while the app
still checks or updates misleads the user. So a package that fails any of the
three conditions above is not described as `pinned`. Either close the gap, or
give the package an `## Unpinned` section in its own README, right after the
intro and before `## Usage`, that names the platforms it concerns and lists:

1. what escapes Nix (the exact behavior, and the install it can reach),
2. why: upstream's switch or its absence, with a link, binary string or
   setting that shows it,
3. what the package and its module already do about it (module, wrapper,
   read-only copy),
4. what would close the gap (an upstream switch, a configuration profile),
   and what to recheck on a bump.

A package whose gap is not documented this way is not accepted. The section
stays only until the gap can be closed: recheck it on every bump, and remove
it when it closes. A package whose behavior has not been audited is listed as
`unpinned` with a section that says so. `pkgs/README.md` marks each package
in its macOS and Linux columns as `pinned`, `pinned (module)`, `unpinned`
(linking to that section) or `–` where the package is not available on that
platform (`meta.platforms` decides). `pinned (module)` is for a platform where
only the package's module enforces a condition: it links to the README's
`## Updates and telemetry`, which says what the package does without the
module. A package that is `unpinned` on one platform and `pinned` on the
other shows both, and the section names the platform. Its Modules column lists
the module kinds (`home`, `darwin`, `nixos`) the package ships.

## Updates and telemetry

Turn off every package's self-update and update check, as "Pinned and
unpinned" requires; updates come from this flake. Also turn off telemetry by
default as a privacy preference where a switch exists. When adding or bumping
a package, look for all three in its docs, its config schema and its binary.

1. Use upstream's documented switch first: a setting, an env var, a flag, or
   an override that upstream offers redistributions.
2. Without one, an undocumented knob will do, but say so in the package README
   and recheck it on every bump: upstream may drop it.
3. Last resort for an update command: a guard wrapper that refuses it.

Update checks and self-updates go through Nix only. A module turns them off
on every activation (or through Nix-managed config), whatever the program's
own config holds, and only the Nix config turns an update check back on, with
a module option (`checkUpdates`). A self-update stays off: it would replace
the store copy, a root daemon could write into the store, and on macOS an
app's updater can replace Home Manager's writable copy of the app
(`targets.darwin.copyApps`, see `modules/README.md`; `read-only-apps`
keeps those copies read-only). Don't call an
app's updater harmless because the store is read-only: say which installs it
can replace. Where an app reads its switch only from managed preferences,
ship a configuration profile (`pkgs/<name>/*.mobileconfig`), except for
Claude Desktop: leave its enterprise policy to the user and document the gap.
Where no setting holds it (an app that starts its own checks whatever its
settings say), say so in the package README instead of claiming it is off.

Telemetry is a default the user can set back: the user's Nix config or the
program's own config wins. So apply it only while that config doesn't set it
(a flag or env var added conditionally), or as a module option.

In the package README, say what is off, how, and how to turn it back on. Where
nothing in the package can turn it off (an updater inside a signed app
bundle), the package is `unpinned`: say that in its `## Unpinned` section (see
"Pinned and unpinned"), with how to turn it off in the app.

## Writing docs

Write READMEs, `LAYOUT.md`, `SECURITY.md` and comments in a neutral
documentation style: say what a package, module or script does, instead of
talking to the reader. No "you", "your" or "for you"; name who it concerns
("the user", "the consuming nixpkgs", "the configuration") or use the passive.
Steps may be imperatives ("Install Nix with flakes enabled"). Quoted program
output, such as an error message, stays as the program prints it.

## Checking changes

```sh
# Build this host's checks (every package, and on Linux the lint of scripts
# and workflows); then evaluate every system's checks. Determinate Nix's
# `--all-systems` builds the other systems' checks too, which fails here.
nix flake check
nix eval --json .#checks --apply 'builtins.mapAttrs (_: builtins.mapAttrs (_: c: c.drvPath))' >/dev/null
nix build .#<name> && ./result/bin/<prog> --version
nix fmt   # nixfmt; checks.formatting fails otherwise
# One check's tool on its own, at the version the checks use.
nix develop -c shellcheck -x pkgs/<name>/update.sh
nix develop -c actionlint .github/workflows/<file>.yml
```

Avoid `--no-build`: its read-only store fails on filtered sources that are
read during evaluation.

A local check builds only the host's own system; CI builds Linux x86_64, Linux
aarch64 and macOS. To try a change in a system config, build that config
against this checkout (`--override-input <input> path:<checkout>`); don't
switch to it unless asked.

## Workflows

Pin actions by commit SHA (with the tag in a comment). Set Nix up in a job
with `.github/actions/nix`, after the checkout. Give secrets only to the
step that needs them, never at job level, and default to
`permissions: contents: read`.

The update workflow opens pull requests for every package, which needs
Settings → Actions → General → "Allow GitHub Actions to create and approve
pull requests". `check.yml` queues publication of checked heads with a
non-forced fast-forward; a stale head is rebased and checked again.
ChatGPT updates additionally run a one-way coexistence smoke check.
Bring other pull requests
up to date with `main` and let their checks pass before merging. Repository
rules must permit the Check job's fast-forward publication (see `LAYOUT.md`).

## Commits

Commits containing Codex contributions include the trailer
`Co-authored-by: Codex <noreply@openai.com>`.

Short imperative subject lines with no prefix. The update workflow commits as
`Update <name> to vX.Y.Z`.

This repo is public. Commits and files must not carry private data:

- No links to private sessions or chats (such as an agent's session trailer).
  This holds for pull request descriptions, comments and reviews too: a tool
  may append a footer that links the session, so check what was posted and
  edit the link out.
- Author and committer emails are noreply addresses only.
- No hostnames, usernames, IPs, local paths or other details of anyone's
  machines in code, comments, docs or commit messages; use `alice`,
  `example.com` and the like in examples.
- READMEs, notes and comments describe a package for anyone who installs it,
  not how its maintainer uses it. Leave out their setup and habits: which
  features, channels or services they run, the other tools they pair it with,
  what they tested on, and incidents seen on their machines. Write such facts
  as upstream behavior or a general case ("a polling channel", "another VPN",
  "a transient API error"); upstream's own release, bug or issue is fine to
  cite.
