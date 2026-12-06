{ mkPackagesFor }:
# Builds pkgs/ against the consumer's nixpkgs. Keep the old namespace as
# a compatibility alias for configurations that have not migrated yet.
final: _prev:
let
  packages = mkPackagesFor final;
in
{
  xn4n = packages;
  xr3t = packages;
}
