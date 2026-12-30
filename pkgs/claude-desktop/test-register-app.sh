#!/usr/bin/env bash
# Test the activation against a fake LaunchServices database, without macOS.
set -euo pipefail
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT
store="$root/store"
old="$store/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa-claude-desktop-1/Applications/Claude.app"
new="$store/bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb-claude-desktop-2/Applications/Claude.app"
other="$store/cccccccccccccccccccccccccccccccc-chatgpt-2/Applications/ChatGPT.app"
manual="$root/Applications/Claude Manual.app"
link="$root/Claude.app"
mkdir -p "$old" "$new" "$other" "$manual"
ln -s "$new" "$link"
export REGISTER_LOG="$root/log" REGISTER_DUMP="$root/dump"
printf 'path: %s (0x123)\n' "$old" "$new" "$other" "$manual" "$old" >"$REGISTER_DUMP"
printf '#!%s\n' "$BASH" >"$root/register"
cat >>"$root/register" <<'MOCK'
set -euo pipefail
if [[ "$1" == -dump ]]; then
  cat "$REGISTER_DUMP"
else
  printf '%s %s\n' "$1" "$2" >>"$REGISTER_LOG"
fi
MOCK
chmod +x "$root/register"
script="$(dirname "$0")/register-app.sh"
bash "$script" "$new" "$link" "$root/register"
printf -- '-f %s\n-u %s\n-f %s\n' "$link" "$old" "$link" >"$root/expected"
diff -u "$root/expected" "$REGISTER_LOG"
[[ -d "$old" && -d "$other" && -d "$manual" ]]
# A mismatched activation link must not change any registration.
rm "$link"
ln -s "$old" "$link"
if bash "$script" "$new" "$link" "$root/register"; then
  echo "Unexpected success on mismatched link" >&2
  exit 1
fi
diff -u "$root/expected" "$REGISTER_LOG"
echo "Claude Desktop activation registration tests passed."
