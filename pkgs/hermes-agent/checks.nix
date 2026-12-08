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

  test ! -e ${hermes}/bin/hermes-desktop
  if grep -Ei '/[^/]+-(electron(-unwrapped)?-[0-9]|hermes-desktop([-.]|$))' ${closure}/store-paths; then
    echo 'Desktop/Electron must not be in the Hermes CLI closure' >&2
    exit 1
  fi
  touch "$out"
''
