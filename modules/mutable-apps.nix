# targets.darwin.mutableApps: installs macOS apps as writable copies that the
# apps' own updaters keep current, and that Nix replaces only with a newer
# pin. See README.md here.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.targets.darwin.mutableApps;
  installer = ../lib/mutable-app-install.sh;
  directory = lib.escapeShellArg cfg.directory;
in
{
  options.targets.darwin.mutableApps = {
    enable = lib.mkEnableOption ''
      writable copies of the macOS apps in `packages`, which the apps' own
      updaters may replace: an app is copied from the Nix store only while no
      copy is installed or the pinned version is newer than the installed one
    '';
    packages = lib.mkOption {
      type = lib.types.listOf lib.types.package;
      default = [ ];
      example = lib.literalExpression "[ pkgs.xn4n.ghostty pkgs.xn4n.telegram ]";
      description = ''
        Packages whose `Applications/*.app` bundles are installed this way.
        Leave them out of `home.packages` and `environment.systemPackages`,
        which install read-only or pinned copies of the same apps.
      '';
    };
    directory = lib.mkOption {
      type = lib.types.str;
      default = "/Applications";
      example = "/Users/alice/Applications";
      description = ''
        The folder the copies go in. `/Applications` is writable by the
        administrators; any other folder has to be writable by the user.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = !lib.any (p: lib.elem p config.home.packages) cfg.packages;
        message = ''
          targets.darwin.mutableApps.packages lists a package that is also in
          home.packages: Home Manager would also copy it, pinned, into
          its own app folder, next to the mutable copy. Install it one way.
        '';
      }
    ];

    home.activation.mutableApps = lib.hm.dag.entryAfter [ "writeBoundary" "copyApps" ] (
      lib.concatMapStrings (package: ''
        for app in ${package}/Applications/*.app; do
          if [[ -d "$app" ]]; then
            run /bin/sh ${installer} "$app" ${directory} ||
              warnEcho "Could not install $app into ${cfg.directory}."
          fi
        done
      '') cfg.packages
    );
  };
}
