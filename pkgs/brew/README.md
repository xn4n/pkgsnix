# brew

[Homebrew](https://brew.sh) (`Homebrew/brew`, BSD-2-Clause), the package
manager for macOS, pinned by release tag and hash, with a nix-darwin module
that links it into the default Apple Silicon prefix, `/opt/homebrew`. The
package and the module are inspired by
[nix-homebrew](https://github.com/zhaofengli/nix-homebrew) (MIT), which this
flake does not import: its `bin/brew` loads `brew.env` files and the caller's
`HOMEBREW_*` variables after its own settings, so they can undo them (see
"What is controlled").

**Systems:** `aarch64-darwin`. Intel macOS is not supported.

**How it's installed:** Homebrew's own scripts at the pinned tag, run with
Nix's Ruby; nothing compiles and nothing is downloaded at run time that the
package ships. Cached by `cache.nixos.org` for the Ruby; the package itself
is a copy of the source with patches.

## Usage

```nix
{
  imports = [ inputs.xn4n.darwinModules.brew ];
  programs.brew = {
    enable = true;
    # The taps, each a pinned store path (a flake input with `flake = false`).
    taps = {
      "homebrew/homebrew-core" = inputs.homebrew-core;
      "homebrew/homebrew-cask" = inputs.homebrew-cask;
    };
  };
  # nix-darwin's own module, which then runs this brew.
  homebrew = {
    enable = true;
    casks = [ "firefox" ];
  };
}
```

`pkgs.xn4n.brew` alone is the `bin/brew` wrapper for `/opt/homebrew` and
Homebrew's code; the module is what creates the prefix. Its activation
script (before nix-darwin's checks, which require a `brew`) creates the
prefix's folders for `user`, links `Library/Homebrew` to the package,
`Library/Taps` to a store folder of the taps and `bin/brew` to the wrapper,
and makes the stand-in for Homebrew's git checkout that `brew` looks for
(`Library/.homebrew-pinned-by-xn4n`, `HOMEBREW_REPOSITORY`, owned by `user`
since `brew install` requires it writable). Homebrew itself keeps no git
checkout, so there is nothing for it to update. The module also puts
`/opt/homebrew/bin` and `/opt/homebrew/sbin` on `PATH`, after Nix's profiles
and before macOS's own folders, as Homebrew's `shellenv` would, so what brew
installs runs by name and a Nix package of the same name wins.

Homebrew calls this a [Tier 3](https://docs.brew.sh/Support-Tiers#tier-3)
configuration: the wrapper sets `HOMEBREW_BREW_WRAPPER`, and `brew bundle`
from a Brewfile in the Nix store is nix-darwin's. The package drops that
notice from the checks before each `brew install`, `reinstall` and `upgrade`;
`brew doctor` still reports it, and the guidance after a failed install still
says to report problems to the third-party provider, not to Homebrew. Report
problems with this package here. The stand-in was named
`.homebrew-is-managed-by-nix` before; Homebrew reads that name as
nix-homebrew's and sends its users there, so the activation renames it.

Where `/opt/homebrew` already holds a Homebrew that its official installer
put there, the activation refuses and says so; remove that prefix first (back
up `brew bundle dump`, `brew list` and the Caskroom). The module does not
migrate it: nix-homebrew's `autoMigrate` deletes the checkout, which this
module leaves to the user.

nix-darwin's `homebrew.taps` runs `brew tap`, which has nothing to change here
(the taps are read-only), so the module asserts it is empty; list the taps in
`programs.brew.taps`.

### Options

| Option | Default | |
|---|---|---|
| `enable` | `false` | Link Homebrew into `/opt/homebrew` and `brew` into the system profile. |
| `package` | this flake's | The brew package. Its default reads formulae and casks from the pinned taps alone, not from Homebrew's JSON API, when `taps` holds `homebrew/homebrew-core` or `homebrew/homebrew-cask`. |
| `taps` | `{ }` | The taps, `"<user>/homebrew-<name>"` to a store path. They are the only taps. |
| `user` | `system.primaryUser` | The owner of the prefix, who runs `brew install`; must be `homebrew.user` when nix-darwin's module is on. |
| `analytics` | `false` | Let Homebrew send analytics. |

## What is controlled

This is about `brew` itself. What it installs (formulae, casks, the Cellar and
the Caskroom) lives outside the Nix store, and many casks update themselves
(`auto_updates`); none of that is covered, so `pinned` for this package says
nothing about the apps installed with it. Casks that matter for Nix control
should be packages of this flake or of nixpkgs instead.

- **Version.** Pinned by the tag in `hashes.json`. `brew update` and
  `brew update-reset` have nothing to do: they say that Homebrew and its taps
  are pinned by Nix and succeed, as does `brew vendor-install` (Homebrew runs
  with Nix's Ruby). The version shown is the pin, not a git checkout's.
- **Self-update and update checks.** `HOMEBREW_NO_AUTO_UPDATE` is exported
  by `brew.sh` itself, so the caller's environment, `brew.env` files
  (`/etc/homebrew`, the prefix's, `~/.homebrew`) and a direct run of
  `Library/Homebrew/brew.sh` all get it, with `HOMEBREW_FORCE_VENDOR_RUBY` and
  `HOMEBREW_RUBY_PATH` cleared. No setting turns it back on; a new Homebrew
  comes with a bump of the flake input.
- **Ruby.** Homebrew's Portable Ruby is a download that Nix did not pin, so
  `setup-ruby-path` is replaced with Nix's Ruby 4.0, and the gems that ship
  with that Ruby are added to the load path after the vendored ones.
- **Analytics.** `HOMEBREW_NO_ANALYTICS` is exported by `brew.sh` the same
  way. Only `programs.brew.analytics = true` turns them on (`brew analytics
  on` then works as upstream's).
- **Taps.** Pinned store paths, read-only. `brew tap <name>` and
  `brew untap` have nothing to do: they say `Homebrew taps are pinned by Nix`
  and succeed (`brew tap` alone still lists the taps). `Tap#install` and
  `Tap#uninstall` fail with that message before any network or file access,
  so the implicit tap of `homebrew/core` or `homebrew/cask` that `brew search`
  and `brew info` attempt when that tap is not pinned stops there.
  `HOMEBREW_NO_INSTALL_FROM_API` is exported by `brew.sh` when the taps hold
  `homebrew/homebrew-core` or `homebrew/homebrew-cask`, so their formulae and
  casks come from the pinned taps and not from `formulae.brew.sh`. Without
  those taps, Homebrew reads the API, whose data is not pinned.
- **Install location.** `bin/brew` fixes the prefix, library and repository and
  keeps upstream's list of variables the caller can't override; its
  environment filter and `brew.env` loading are upstream's.

Each switch is in the source, not in a wrapper: the checks run `brew.sh`
directly with the update and analytics variables set to turn them on, and
`brew update`, `brew vendor-install` and `brew tap` still change nothing.

`brew doctor` does not check for a git origin on Homebrew or for git
checkouts of `homebrew/core` and `homebrew/cask`: here they are store paths
pinned by the flake, and the advice those checks give (add a remote, delete
the tap and tap it again) cannot apply.

`brew config` lists only the `HOMEBREW_*` variables of the caller's
environment, so it does not show `HOMEBREW_NO_AUTO_UPDATE`,
`HOMEBREW_NO_ANALYTICS` or `HOMEBREW_NO_INSTALL_FROM_API`, which `brew.sh`
exports after reading it. They are in effect all the same: `brew analytics
state` reports analytics disabled, and `brew ruby -e 'p
ENV.select { |k, _| k.start_with?("HOMEBREW_NO") }'` shows the three.

What does not change: the prefix, `Cellar` and `Caskroom` belong to `user`,
so anything that user runs can write there, and a second Homebrew installed
by upstream's script into another prefix is outside the package.
`brew install-bundler-gems` and other developer commands that install gems
fail, since the vendored folder is in the store.

## Updates and telemetry

- Self-update, update checks, `brew update`, Portable Ruby downloads: off,
  not switchable by the user; update this flake instead.
- Analytics: off; `programs.brew.analytics = true` turns them on.
- Formulae and casks the user installs are downloaded as Homebrew does,
  checked against the sha256 their tap defines (a cask with `sha256
  :no_check` is not checked).

## Maintenance

`update.sh` (`update.yml`, as a pull request) bumps `hashes.json` to the
latest release. On a bump, recheck:

- the patch anchors in `package.nix` (the build fails on a missing one):
  `brew.sh`'s `source .../utils/os.sh` and `set-homebrew-version-from-git`,
  `homebrew-update()` in `cmd/update.sh`, `def run` in `cmd/tap.rb` and
  `cmd/untap.rb`, `def install(quiet: false,
  clone_target: nil,` and `def uninstall(manual: false)` in `tap.rb`,
  `check_for_third_party_homebrew` in `supported_configuration_checks` of
  `diagnostic.rb` (and that the macOS override still calls `super`),
  `check_brew_git_origin`, `check_coretap_integrity` and
  `check_casktap_integrity` in `diagnostic.rb`,
  `setup-ruby-path` in
  `utils/ruby.sh`, and the `# These variables are exported` marker in
  `bin/brew`;
- upstream's `bin/brew` for new variables or checks the tail depends on, and
  `utils/ruby.sh` for the required Ruby version (`HOMEBREW_REQUIRED_RUBY_VERSION`
  against `ruby_4_0`);
- `Library/Homebrew/env_config.rb` for new switches of updates, analytics or
  downloads of code (`HOMEBREW_*`);
- `Library/Homebrew/os/third_party_homebrew.rb`, for the names it reads as
  another tool's (the stand-in's name must not be one);
- the gems `vendor/bundle/bundler/setup.rb` expects against the Ruby's bundled
  ones (a missing one shows as a `LoadError` on `brew --version`).
