#!/usr/bin/env bash
# Disposable native macOS CI only. No app launch, no user data, no global reset.
set -euo pipefail
[[ "$(uname -s)" == Darwin ]]
[[ "${CI:-}" == true ]] || { echo "Only run on a disposable CI Mac" >&2; exit 1; }
lsreg=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
old=$(nix build --no-link --print-out-paths 'github:xn4n/pkgsnix/0c503a533452683bd641f20a95cc41535a96b1b5#claude-desktop')
new=$(nix build --no-link --print-out-paths .#claude-desktop)
old_app="$old/Applications/Claude.app"
new_app="$new/Applications/Claude.app"
[[ "$old" == /nix/store/* && "$new" == /nix/store/* && "$old" != "$new" ]]
scratch=$(mktemp -d)
link="$scratch/Claude.app"
cleanup() {
  "$lsreg" -u "$old_app" || true
  "$lsreg" -u "$new_app" || true
  rm -rf "$scratch"
}
trap cleanup EXIT
id=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$new_app/Contents/Info.plist")
[[ "$id" == "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$old_app/Contents/Info.plist")" ]]
echo "Bundle identifier: $id"
echo "Old app: $old_app"
echo "New app: $new_app"
cat >"$scratch/lookup.swift" <<'SWIFT'
import AppKit
import Foundation
let id = CommandLine.arguments[1]
let apps = NSWorkspace.shared.urlsForApplications(withBundleIdentifier: id)
for app in apps {
    print(app.path)
}
SWIFT
/usr/bin/swiftc "$scratch/lookup.swift" -o "$scratch/lookup"
lookup() { "$scratch/lookup" "$id"; }
assert_single() {
  local expected=$1 found attempt
  for attempt in {1..10}; do
    found=$(lookup)
    printf 'LaunchServices entries (attempt %s):\n%s\n' "$attempt" "$found"
    if [[ "$found" == "$expected" || "$found" == "$link" ]]; then
      [[ "$(realpath "$found")" == "$expected" ]] && return 0
    fi
    sleep 2
  done
  echo "Expected exactly one registered Claude.app resolving to $expected" >&2
  return 1
}
ln -s "$old_app" "$link"
"$lsreg" -f "$link"
echo "Stage 1: old version only"
assert_single "$old_app"
# Simulate a switch, leaving the old store path present and bootable for rollback.
ln -s "$new_app" "$scratch/next"
mv -fh "$scratch/next" "$link"
[[ -L "$link" && "$(realpath "$link")" == "$new_app" ]]
[[ -L "$new/bin/claude-desktop" ]]
[[ "$(realpath "$new/bin/claude-desktop")" == "$(realpath "$link/Contents/MacOS/Claude")" ]]
echo "Finder link and Terminal command resolve to identical store executable."
"$lsreg" -f "$link"
echo "Stage 2: entries before targeted cleanup"
lookup
"$lsreg" -u "$old_app"
"$lsreg" -f "$link"
echo "Stage 3: entries after targeted cleanup"
assert_single "$new_app"
[[ -d "$old_app" ]]
echo "PASS: only the active Claude is registered, old generation remains available."
