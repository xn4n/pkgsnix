# Extract just the signed bundle from a hash-pinned DMG. Some Chromium DMGs
# use XZ compression, which Linux undmg cannot unpack.
{
  lib,
  src,
  bundle,
}:
''
  dmgDir=$(mktemp -d)
  # Level 6 allows in-tree relative parent links used by Chromium helpers,
  # while keeping 7-Zip's output-root and chained-link safety checks.
  7zz x -bd -bb0 -snld6 "-o$dmgDir" ${lib.escapeShellArg (toString src)} ${lib.escapeShellArg "-ir!${bundle}"}
  mapfile -d "" -t dmgApps < <(find "$dmgDir" -maxdepth 2 -type d -name ${lib.escapeShellArg bundle} -print0)
  if [ "''${#dmgApps[@]}" -ne 1 ]; then
    echo "Expected exactly one ${bundle} in the disk image" >&2
    exit 1
  fi
  dmgApp="''${dmgApps[0]}"
''
