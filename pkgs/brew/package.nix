{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  ruby_4_0,
  # Whether the formulae and casks come from the pinned taps only (the module
  # sets this when its taps hold homebrew-core or homebrew-cask) rather than
  # from Homebrew's JSON API, which is not pinned.
  noInstallFromApi ? false,
  # Whether analytics may be sent. The module's `analytics` option sets it;
  # nothing else turns them back on.
  analytics ? false,
}:

# Homebrew, pinned, with its self-update, analytics and downloads of code
# switched off inside the source; see README.md here.
let
  sources = lib.importJSON ./hashes.json;
  inherit (sources) version hashes;
  ruby = ruby_4_0;
  # Where the module puts the installation; Apple Silicon's default prefix.
  prefix = "/opt/homebrew";
in
stdenvNoCC.mkDerivation {
  pname = "brew";
  inherit version;

  src = fetchFromGitHub {
    owner = "Homebrew";
    repo = "brew";
    tag = version;
    hash = hashes.src;
  };

  dontConfigure = true;
  dontBuild = true;
  # Nothing is compiled, and bin/brew keeps /bin/bash, the shell Homebrew runs
  # under; the fixup would also strip the ELF test fixtures.
  dontFixup = true;

  installPhase = ''
        runHook preInstall

        mkdir -p "$out/Library" "$out/bin"
        cp -r Library/Homebrew "$out/Library/Homebrew"
        chmod -R u+w "$out/Library"
        cd "$out/Library/Homebrew"

        # Fail the build when an anchor of a patch is gone, so a bump that moves
        # one is noticed here and not on a user's machine.
        expect() { grep -qF -- "$1" "$2" || { echo "patch anchor missing in $2: $1" >&2; exit 1; }; }

        # The settings Nix owns, forced at the top of brew.sh: no environment
        # variable, brew.env file or direct call of brew.sh can undo them.
        expect 'source "''${HOMEBREW_LIBRARY}/Homebrew/utils/os.sh"' brew.sh
        substituteInPlace brew.sh --replace-fail \
          'source "''${HOMEBREW_LIBRARY}/Homebrew/utils/os.sh"' \
          'export HOMEBREW_NO_AUTO_UPDATE=1${
            lib.optionalString (!analytics) " HOMEBREW_NO_ANALYTICS=1"
          }${lib.optionalString noInstallFromApi " HOMEBREW_NO_INSTALL_FROM_API=1"}
        export HOMEBREW_BREW_WRAPPER="${prefix}/bin/brew"
        unset HOMEBREW_FORCE_VENDOR_RUBY HOMEBREW_RUBY_PATH
        source "''${HOMEBREW_LIBRARY}/Homebrew/utils/os.sh"'

        # The version is the pin, not what git reports for a checkout.
        expect 'set-homebrew-version-from-git' brew.sh
        substituteInPlace brew.sh --replace-fail \
          'set-homebrew-version-from-git' 'HOMEBREW_VERSION="${version}"'

        # `brew update` and `brew update-reset` would move the checkout and the
        # taps. Here there is nothing for them to do, which is how it should be:
        # they say where updates come from and succeed. So does
        # `brew vendor-install`: Homebrew runs with Nix's Ruby and needs none.
        updmsg='Homebrew and its taps are pinned by Nix, so there is nothing to update here; update them through the flake.'
        expect 'homebrew-update()' cmd/update.sh
        sed -i "/^homebrew-update()\$/,/^{\$/ s|^{\$|{\n  echo \"$updmsg\"\n  exit 0|" cmd/update.sh
        expect "$updmsg" cmd/update.sh
        printf '\necho "%s"\nexit 0\n' "$updmsg" > cmd/update-reset.sh.new
        mv cmd/update-reset.sh.new cmd/update-reset.sh
        printf '\necho "%s"\nexit 0\n' \
          'Homebrew runs with the Ruby Nix pins, so there is nothing to install here.' > cmd/vendor-install.sh.new
        mv cmd/vendor-install.sh.new cmd/vendor-install.sh

        # Taps are the store paths the module links in. Adding one (`brew tap`,
        # or the implicit tap of homebrew/core or homebrew/cask when it is not
        # pinned) would clone from GitHub, and removing one would delete a link
        # Nix owns. `brew tap <name>` and `brew untap` have nothing to do and
        # say so, like `brew update`; `brew tap` alone still lists the taps.
        # Tap#install and Tap#uninstall, which other commands call for an
        # implicit tap, fail before any network or file access, since those
        # commands cannot go on without the tap.
        tapmsg='Homebrew taps are pinned by Nix; change them in programs.brew.taps.'
        expect '      def run' cmd/tap.rb
        expect '      def run' cmd/untap.rb
        sed -i "0,/^      def run\$/ s|^      def run\$|      def run\n        unless args.no_named? \&\& !args.repair?\n          puts \"$tapmsg\"\n          return\n        end|" cmd/tap.rb
        sed -i "0,/^      def run\$/ s|^      def run\$|      def run\n        puts \"$tapmsg\"\n        return|" cmd/untap.rb
        for f in cmd/tap.rb cmd/untap.rb; do
          [ "$(grep -cF "puts \"$tapmsg\"" "$f")" = 1 ] || { echo "$f: patch not applied" >&2; exit 1; }
        done
        expect '  def install(quiet: false, clone_target: nil,' tap.rb
        expect '  def uninstall(manual: false)' tap.rb
        sed -i "/^  def install(quiet: false, clone_target: nil,\$/,/^    require \"descriptions\"\$/ s|^    require \"descriptions\"\$|    odie \"$tapmsg\"\n    require \"descriptions\"|" tap.rb
        sed -i "/^  def uninstall(manual: false)\$/a\\    odie \"$tapmsg\"" tap.rb
        [ "$(grep -cF "    odie \"$tapmsg\"" tap.rb)" = 2 ] || { echo "tap.rb: patch not applied" >&2; exit 1; }

        # Homebrew detects this wrapper as a third-party configuration (Tier 3)
        # and says so before every install. The notice is dropped from the
        # pre-install checks only: `brew doctor` still runs the check, and the
        # guidance after a failure still points to the third-party provider.
        expect '          check_for_third_party_homebrew' diagnostic.rb
        sed -i '/^      def supported_configuration_checks$/,/^      end$/ { /^          check_for_third_party_homebrew$/d; }' diagnostic.rb
        if sed -n '/^      def supported_configuration_checks$/,/^      end$/p' diagnostic.rb | grep -q check_for_third_party_homebrew; then
          echo "diagnostic.rb: patch not applied" >&2
          exit 1
        fi
        expect 'def check_for_third_party_homebrew' diagnostic.rb

        # `brew doctor` checks that Homebrew and its core and cask taps are git
        # checkouts with Homebrew's remotes. Here they are store paths pinned by
        # the flake, so those findings (and their advice to delete the taps or
        # add a remote) never apply: the three checks find nothing.
        for check in check_brew_git_origin check_coretap_integrity check_casktap_integrity; do
          expect "      def $check" diagnostic.rb
          sed -i "/^      def $check\$/a\\        return # pinned by Nix: no git checkout to examine" diagnostic.rb
          sed -n "/^      def $check\$/{n;p;}" diagnostic.rb | grep -q '^        return # pinned by Nix' || {
            echo "diagnostic.rb: $check not patched" >&2
            exit 1
          }
        done

        # The Ruby is Nix's: Homebrew's own is a download (Portable Ruby) that Nix
        # did not pin. With --disable=gems, the gems that ship with Ruby are not
        # found, so they are added to the load path after the vendored ones.
        expect 'setup-ruby-path()' utils/ruby.sh
        cat >> utils/ruby.sh <<'EOS'

    setup-ruby-path()
    {
      HOMEBREW_RUBY_PATH="${ruby}/bin/ruby"
      HOMEBREW_BOOTSNAP_GEM_PATH=""
      export HOMEBREW_RUBY_PATH HOMEBREW_BOOTSNAP_GEM_PATH
    }
    EOS
        chmod u+w vendor/bundle/bundler vendor/bundle/bundler/setup.rb
        cat >> vendor/bundle/bundler/setup.rb <<'EOS'
    gem_root = File.join(RbConfig::CONFIG["rubylibprefix"], "gems", RbConfig::CONFIG["ruby_version"])
    Dir[File.join(gem_root, "gems", "*", "lib")].each { |d| $:.push(d) }
    Dir[File.join(gem_root, "extensions", "*", "*", "*")].each { |d| $:.push(d) }
    EOS

        # bin/brew with the installation fixed by Nix instead of found from the
        # file's location: upstream's script from its list of variables on.
        cd "$NIX_BUILD_TOP/$sourceRoot"
        tail="$(sed -n '/^# These variables are exported in this file/,$p' bin/brew)"
        [ -n "$tail" ] || { echo "bin/brew: anchor missing" >&2; exit 1; }
        {
          printf '%s\n' \
            '#!/bin/bash -pu' \
            'set -u' \
            'set +o posix' \
            'export HOMEBREW_PREFIX="${prefix}"' \
            'export HOMEBREW_LIBRARY="${prefix}/Library"' \
            'export HOMEBREW_REPOSITORY="${prefix}/Library/.homebrew-pinned-by-xn4n"' \
            'export HOMEBREW_BREW_FILE="${prefix}/bin/brew"'
          printf '%s\n' "$tail"
        } > "$out/bin/brew"
        chmod +x "$out/bin/brew"

        install -Dm644 LICENSE.txt "$out/share/doc/brew/LICENSE.txt"

        runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck

    # A prefix of its own, since the wrapper's is ${prefix}; brew.sh run
    # directly, past the wrapper, with the variables that switch updates and
    # analytics on.
    p="$TMPDIR/prefix"
    mkdir -p "$p/Library/.homebrew-pinned-by-xn4n/.git" "$p/bin" "$TMPDIR/home"
    touch "$p/Library/.homebrew-pinned-by-xn4n/.git/HEAD"
    ln -s "$out/Library/Homebrew" "$p/Library/Homebrew"
    run() {
      env -i HOME="$TMPDIR/home" PATH=/usr/bin:/bin \
        HOMEBREW_PREFIX="$p" HOMEBREW_LIBRARY="$p/Library" \
        HOMEBREW_REPOSITORY="$p/Library/.homebrew-pinned-by-xn4n" \
        HOMEBREW_BREW_FILE="$p/bin/brew" HOMEBREW_USER_CONFIG_HOME="$TMPDIR/home/.homebrew" \
        HOMEBREW_NO_AUTO_UPDATE=0 HOMEBREW_NO_ANALYTICS=0 HOMEBREW_DEVELOPER=1 \
        /bin/bash -p "$p/Library/Homebrew/brew.sh" "$@"
    }
    test "$(run --version | head -n1)" = "Homebrew $version"
    # Captured first: grep -q ending a pipe early fails it under pipefail.
    out_analytics="$(run analytics state 2>&1)"
    [[ $out_analytics == *"analytics are disabled"* ]]
    # Nothing to do: each says why and succeeds, without network access.
    for cmd in update update-reset "vendor-install ruby" "tap foo/bar" "untap foo/bar"; do
      # shellcheck disable=SC2086
      out_cmd="$(run $cmd 2>&1)" || { echo "brew $cmd failed: $out_cmd" >&2; exit 1; }
      [[ $out_cmd == *"Nix"* ]]
      [[ $out_cmd != *"Error"* ]]
    done
    grep -q 'HOMEBREW_PREFIX="${prefix}"' "$out/bin/brew"

    runHook postInstallCheck
  '';

  meta = {
    description = "Homebrew, the macOS package manager, pinned and without self-update or analytics";
    homepage = "https://brew.sh";
    changelog = "https://github.com/Homebrew/brew/releases/tag/${version}";
    license = lib.licenses.bsd2;
    mainProgram = "brew";
    platforms = [ "aarch64-darwin" ];
    sourceProvenance = [ lib.sourceTypes.fromSource ];
  };
}
