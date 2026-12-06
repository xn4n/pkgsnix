#!/bin/sh
# Usage: mutable-app-install.sh STORE_APP TARGET_DIR
#
# Copies the app bundle STORE_APP (in the Nix store) into TARGET_DIR as a
# writable bundle, only when no copy of it is there yet or the store's version
# is newer than the installed one. An installed copy that is equal or newer
# (the app's own updater ran) is left alone, so the updater keeps working
# between activations. Versions compare as CFBundleShortVersionString, then
# CFBundleVersion, with `sort -V`. A copy whose app is running is not replaced;
# the next activation retries.
#
# MUTABLE_APPS_PLUTIL, MUTABLE_APPS_DITTO and MUTABLE_APPS_PGREP replace the
# macOS tools, for tests.
set -eu

plutil=${MUTABLE_APPS_PLUTIL:-/usr/bin/plutil}
ditto=${MUTABLE_APPS_DITTO:-/usr/bin/ditto}
pgrep=${MUTABLE_APPS_PGREP:-/usr/bin/pgrep}

store=${1%/}
dir=${2%/}
name=${store##*/}
dest=$dir/$name

plist() { "$plutil" -extract "$2" raw -o - "$1/Contents/Info.plist" 2>/dev/null || true; }

# newer A B: A sorts after B.
newer() {
  [ "$1" != "$2" ] && [ "$(printf '%s\n%s\n' "$1" "$2" | sort -V | tail -n 1)" = "$1" ]
}

new_short=$(plist "$store" CFBundleShortVersionString)
new_build=$(plist "$store" CFBundleVersion)

if [ -e "$dest" ]; then
  old_short=$(plist "$dest" CFBundleShortVersionString)
  old_build=$(plist "$dest" CFBundleVersion)
  if [ -z "$old_short$old_build" ]; then
    echo "mutable-apps: $dest has no readable version; leaving it alone" >&2
    exit 0
  fi
  if newer "$new_short" "$old_short" ||
    { [ "$new_short" = "$old_short" ] && newer "$new_build" "$old_build"; }; then
    :
  else
    echo "mutable-apps: keeping $name $old_short ($old_build); pinned is $new_short ($new_build)"
    exit 0
  fi
  if "$pgrep" -f "$dest/Contents/MacOS/" >/dev/null 2>&1; then
    echo "mutable-apps: $name is running; not replacing it with $new_short" >&2
    exit 0
  fi
fi

mkdir -p "$dir"
staged=$dir/.$name.nix-new
old=$dir/.$name.nix-old
rm -rf "$staged" "$old"
"$ditto" "$store" "$staged"
chmod -R u+w "$staged"
if [ -e "$dest" ]; then
  mv "$dest" "$old"
fi
mv "$staged" "$dest"
rm -rf "$old"
echo "mutable-apps: installed $name $new_short ($new_build) into $dir"
