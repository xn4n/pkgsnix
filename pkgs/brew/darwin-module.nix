self:
{
  config,
  lib,
  pkgs,
  ...
}:

# The Homebrew installation in /opt/homebrew, with the pinned brew and taps
# linked in; see README.md here.
let
  inherit (lib)
    literalExpression
    mkEnableOption
    mkIf
    mkOption
    types
    ;
  cfg = config.programs.brew;
  prefix = "/opt/homebrew";
  library = "${prefix}/Library";
  # HOMEBREW_REPOSITORY: a stand-in for Homebrew's git checkout. Its name is
  # this flake's own; Homebrew takes `.homebrew-is-managed-by-nix` (the name
  # this module used before) for nix-homebrew and sends its users there.
  repository = "${library}/.homebrew-pinned-by-xn4n";
  # The prefix's own folders, as Homebrew's installer creates them.
  folders = [
    "bin"
    "etc"
    "include"
    "lib"
    "opt"
    "sbin"
    "share"
    "var"
    "Cellar"
    "Caskroom"
    "Frameworks"
  ];
  # Taps/<user>/<repository>, each a store path.
  tapsDir = pkgs.linkFarm "brew-taps" (
    lib.mapAttrsToList (name: path: {
      name = "${name}";
      inherit path;
    }) cfg.taps
  );
  pinsApi = cfg.taps ? "homebrew/homebrew-core" || cfg.taps ? "homebrew/homebrew-cask";
in
{
  options.programs.brew = {
    enable = mkEnableOption "Homebrew, pinned by this flake";
    package = mkOption {
      type = types.package;
      default = self.packages.${pkgs.stdenv.hostPlatform.system}.brew.override {
        noInstallFromApi = pinsApi;
        inherit (cfg) analytics;
      };
      defaultText = literalExpression "xn4n.packages.\${pkgs.stdenv.hostPlatform.system}.brew";
      description = ''
        Homebrew package to link in. The default reads formulae and casks from
        the pinned taps alone, instead of Homebrew's JSON API, when `taps`
        holds `homebrew/homebrew-core` or `homebrew/homebrew-cask`.
      '';
    };
    analytics = mkEnableOption "Homebrew's analytics, which are off otherwise" // {
      description = ''
        Whether Homebrew may send analytics. Off by default, and only this
        option turns them on: `brew analytics on`, the environment and
        `brew.env` files cannot.
      '';
    };
    user = mkOption {
      type = types.str;
      default = config.system.primaryUser;
      defaultText = literalExpression "config.system.primaryUser";
      description = ''
        The user that owns the Homebrew prefix, and so the user that
        `brew install` and `brew bundle` run as.
      '';
    };
    taps = mkOption {
      type = types.attrsOf types.path;
      default = { };
      example = literalExpression ''
        {
          "homebrew/homebrew-core" = inputs.homebrew-core;
          "homebrew/homebrew-cask" = inputs.homebrew-cask;
        }
      '';
      description = ''
        The taps, by `<user>/<repository>` (the repository with its
        `homebrew-` prefix), each a path in the Nix store that the
        configuration pins (a flake input, `fetchFromGitHub`). They are the
        only taps: `brew tap` cannot add another, and `brew update` is
        refused. Taps outside this list are not read, so with none listed
        Homebrew has no formulae or casks except those its JSON API serves.
      '';
    };
  };

  config = mkIf cfg.enable {
    assertions = [
      {
        assertion = !config.homebrew.enable || config.homebrew.user == cfg.user;
        message = "programs.brew.user (${cfg.user}) must be homebrew.user (${config.homebrew.user}): the prefix is owned by the user that runs brew bundle.";
      }
      {
        assertion = !config.homebrew.enable || config.homebrew.taps == [ ];
        message = "homebrew.taps cannot be used with programs.brew: the taps are pinned in programs.brew.taps, and `brew tap` has nothing to change.";
      }
    ];

    environment.systemPackages = [ cfg.package ];
    # What brew installs, after Nix's profiles (order 1000) and before macOS's
    # own folders (1200), where Homebrew's `shellenv` puts them.
    environment.systemPath = lib.mkOrder 1100 [ "${prefix}/bin:${prefix}/sbin" ];

    # Before the checks, which require a brew for homebrew.enable.
    system.activationScripts.preActivation.text = ''
      brew_setup() {
        local lib=${library} dir
        # An installation of Homebrew's own installer is left alone: its
        # prefix would have to be removed by hand (see the README).
        if [ -e "$lib/Homebrew" ] && [ ! -L "$lib/Homebrew" ]; then
          echo "brew: ${prefix} holds a Homebrew that Nix did not install; remove it to use programs.brew (see its README)" >&2
          return 1
        fi
        if [ -e "$lib/Taps" ] && [ ! -L "$lib/Taps" ]; then
          /bin/rmdir "$lib/Taps" 2>/dev/null || {
            echo "brew: $lib/Taps holds taps that Nix did not install; remove them to use programs.brew" >&2
            return 1
          }
        fi
        /bin/mkdir -p ${prefix}/bin "$lib" || return 1
        for dir in ${lib.escapeShellArgs folders}; do
          /bin/mkdir -p "${prefix}/$dir" || return 1
        done
        /bin/ln -sfn ${cfg.package}/Library/Homebrew "$lib/Homebrew" || return 1
        /bin/ln -sfn ${tapsDir} "$lib/Taps" || return 1
        # A stand-in for Homebrew's git checkout, which brew looks for.
        /bin/mkdir -p ${repository}/.git || return 1
        /usr/bin/touch ${repository}/.git/HEAD || return 1
        # The stand-in under its earlier name, if it is still the empty one
        # this module made.
        local old="$lib/.homebrew-is-managed-by-nix"
        if [ -d "$old" ] && [ ! -L "$old" ] && [ ! -s "$old/.git/HEAD" ]; then
          /bin/rm -f "$old/.git/HEAD"
          /bin/rmdir "$old/.git" "$old" 2>/dev/null || true
        fi
        /bin/ln -sfn ${cfg.package}/bin/brew ${prefix}/bin/brew || return 1
        # The user owns the prefix and its folders, which brew installs
        # into; the pinned code and taps are symlinks into the read-only store.
        /usr/sbin/chown ${lib.escapeShellArg cfg.user}:admin ${prefix} "$lib" || return 1
        for dir in ${lib.escapeShellArgs folders}; do
          /usr/sbin/chown ${lib.escapeShellArg cfg.user}:admin "${prefix}/$dir" || return 1
        done
        /usr/sbin/chown -h ${lib.escapeShellArg cfg.user}:admin ${prefix}/bin/brew "$lib/Homebrew" "$lib/Taps" || return 1
        # brew requires HOMEBREW_REPOSITORY to be writable by its user before
        # it installs anything.
        /usr/sbin/chown -R ${lib.escapeShellArg cfg.user}:admin ${repository} || return 1
      }
      brew_setup || echo "brew: the Homebrew prefix is not set up" >&2
    '';
  };
}
