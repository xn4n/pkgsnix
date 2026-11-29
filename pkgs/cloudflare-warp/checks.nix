# checks.<system>.warp-launchd-syntax and warp-exclusions (flake.nix): the
# launchd daemon's shell script with each exclusion setting, as nix-darwin
# writes it, parses; and tests.py's mock-CLI tests of apply-exclusions.sh.
# `darwinSystem`: the module checks' nix-darwin configuration
# (checks/modules.nix).
{
  lib,
  pkgs,
  darwinSystem,
}:
{
  warp-launchd-syntax =
    let
      variants = [
        { }
        { excludeRayfish = true; }
        { excludeHosts = [ "example.com" ]; }
        {
          excludeRayfish = true;
          excludeHosts = [ "example.com" ];
        }
      ];
      scripts = map (
        settings:
        let
          test = darwinSystem.extendModules {
            modules = [ { services.cloudflare-warp = settings; } ];
          };
          command = lib.last test.config.launchd.daemons.cloudflare-warp.serviceConfig.ProgramArguments;
        in
        pkgs.writeText "warp-launchd-script" (builtins.unsafeDiscardStringContext command)
      ) variants;
    in
    pkgs.runCommand "warp-launchd-syntax" { nativeBuildInputs = [ pkgs.bash ]; } ''
      ${lib.concatMapStringsSep "\n" (script: "bash --posix -n ${script}") scripts}
      touch "$out"
    '';
  warp-exclusions =
    pkgs.runCommand "warp-exclusions"
      {
        nativeBuildInputs = [
          pkgs.bash
          pkgs.python3
          pkgs.coreutils
          pkgs.gawk
          pkgs.gnugrep
        ];
      }
      ''
        mkdir work
        export WARP_TEST_TMPDIR="$PWD/work"
        python3 ${./tests.py} ${./apply-exclusions.sh}
        touch "$out"
      '';
}
