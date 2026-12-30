{
  lib,
  pkgs,
  config,
}:
let
  cli =
    if config == null then
      null
    else
      lib.findFirst (
        p: lib.getName p == "claude-desktop-launcher"
      ) (throw "Claude Desktop store-only launcher was not installed") config.home.packages;
  app =
    if config == null then
      null
    else
      "${config.programs.claude-desktop.package}/Applications/Claude.app";
in
pkgs.runCommand "claude-desktop-registration"
  {
    nativeBuildInputs = [ pkgs.bash ];
  }
  (
    ''
      mkdir test
      cp ${./register-app.sh} test/register-app.sh
      cp ${./test-register-app.sh} test/test-register-app.sh
      bash test/test-register-app.sh
      cp ${./check-running.sh} test/check-running.sh
      cp ${./test-check-running.sh} test/test-check-running.sh
      bash test/test-check-running.sh
    ''
    + lib.optionalString (config != null) ''
      test -L ${cli}/bin/claude-desktop
      test "$(readlink ${cli}/bin/claude-desktop)" = "${app}/Contents/MacOS/Claude"
      test "${config.home.file."Applications/Claude.app".source}" = "${app}"
      test ! -e ${cli}/Applications
    ''
    + ''
      touch "$out"
    ''
  )
