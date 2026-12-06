{
  buildEnv,
  chatgpt,
  codex,
  python3,
  runCommand,
}:
let
  # Do not ignore collisions: both packages must fit in one user profile.
  profile = buildEnv {
    name = "chatgpt-codex-profile";
    paths = [
      chatgpt
      codex
    ];
    pathsToLink = [
      "/Applications"
      "/bin"
    ];
  };
in
runCommand "chatgpt-codex-coexistence" { nativeBuildInputs = [ python3 ]; } ''
  export HOME="$TMPDIR/home"
  export CODEX_HOME="$HOME/.codex"
  mkdir -p "$CODEX_HOME"
  printf '%s\n' 'check_for_update_on_startup = false' > "$CODEX_HOME/config.toml"
  cp "$CODEX_HOME/config.toml" "$TMPDIR/config.toml"
  export PATH="${profile}/bin:$PATH"

  test "$(command -v codex)" = "${profile}/bin/codex"
  test "$(command -v chatgpt)" = "${profile}/bin/chatgpt"
  test "$(codex --version)" = "codex-cli ${codex.version}"
  # The wrapper selects the Nix CLI's daemon in an isolated CODEX_HOME.
  test "$(readlink "$CODEX_HOME/packages/app-server-daemon/current")" = "${codex.appServerDaemon}"
  cmp "$CODEX_HOME/config.toml" "$TMPDIR/config.toml"

  python3 - "${profile}" "${codex}" "${chatgpt}" <<'PY'
  import pathlib
  import plistlib
  import sys

  profile, codex, chatgpt = map(pathlib.Path, sys.argv[1:])
  for name, package in (("codex", codex), ("chatgpt", chatgpt)):
      assert (profile / "bin" / name).resolve() == (package / "bin" / name).resolve()
  app = profile / "Applications" / "ChatGPT.app"
  assert app.resolve() == (chatgpt / "Applications" / "ChatGPT.app").resolve()
  with (app / "Contents" / "Info.plist").open("rb") as f:
      assert plistlib.load(f)["CFBundleIdentifier"] == "com.openai.codex"
  PY
  touch "$out"
''
