{ pkgs, hermes }:

let
  pin = builtins.fromJSON (builtins.readFile ./hashes.json);
  closure = pkgs.closureInfo { rootPaths = [ hermes ]; };
in
pkgs.runCommand "hermes-agent-cli-check" { } ''
  export HOME="$TMPDIR/home"
  export HERMES_HOME="$HOME/.hermes"
  mkdir -p "$HERMES_HOME"

  ${hermes}/bin/hermes --version > version.txt
  cat version.txt
  grep -F 'v${pin.version}' version.txt
  ${hermes}/bin/hermes gateway --help > /dev/null
  ${hermes.hermesVenv}/bin/python3 -I -c 'import croniter, mcp, telegram'

  if ${hermes}/bin/hermes pm install chromium > install.txt 2>&1; then
    echo 'The CLI unexpectedly allowed a runtime install' >&2
    exit 1
  fi
  cat install.txt
  grep -F 'managed by Nix' install.txt

  ${hermes.hermesVenv}/bin/python3 -I - <<'PYTHON'
  from hermes_cli import browser_runtime
  from hermes_cli import plugins_cadence
  from hermes_cli.source_check import check_for_updates
  from pm.install import lazy_installs_allowed

  assert check_for_updates(passive=True)["reason"] == "disabled"
  assert check_for_updates(passive=False)["reason"] == "disabled"
  assert not lazy_installs_allowed()
  assert plugins_cadence.check_interval_hours(lambda *_: 24) == 0
  browser_runtime._configured_executable = lambda: "/tmp/chromium"
  assert browser_runtime.chromium_executable() is None
  browser_runtime._configured_executable = lambda: "/nix/store/browser/bin/chromium"
  assert browser_runtime.chromium_executable() == "/nix/store/browser/bin/chromium"
  PYTHON

  test ! -e ${hermes}/bin/hermes-desktop
  if grep -Ei '/[^/]+-(electron(-unwrapped)?-[0-9]|hermes-desktop([-.]|$))' ${closure}/store-paths; then
    echo 'Desktop/Electron must not be in the Hermes CLI closure' >&2
    exit 1
  fi
  touch "$out"
''
