# checks.<linux>.lint (flake.nix): shellcheck over every shell script, and
# actionlint (which runs shellcheck on the `run` scripts too) over the
# workflows (with the Nix setup action they use). Its source is only those
# files, so other changes do not rebuild it.
{ lib, pkgs }:
pkgs.runCommand "lint"
  {
    nativeBuildInputs = [
      pkgs.actionlint
      pkgs.shellcheck
    ];
    src = lib.fileset.toSource {
      root = ../.;
      fileset = lib.fileset.unions [
        ../.github/actionlint.yaml
        ../.github/workflows
        ../.github/actions
        (lib.fileset.fileFilter (file: file.hasExt "sh") ../ci)
        (lib.fileset.fileFilter (file: file.hasExt "sh") ../scripts)
        (lib.fileset.fileFilter (file: file.hasExt "sh") ../pkgs)
        ../lib/mutable-app-install.sh
      ];
    };
  }
  ''
    cd "$src"
    find ci scripts pkgs -name '*.sh' -exec shellcheck -x {} +
    shellcheck lib/mutable-app-install.sh
    actionlint -config-file .github/actionlint.yaml .github/workflows/*.yml
    touch "$out"
  ''
