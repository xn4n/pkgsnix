{ aliasesFor, mkPackagesFor }:
# Builds pkgs/ against the consumer's nixpkgs and puts it under `pkgs.xn4n`.
# The flake's own `packages` use this repo's pinned nixpkgs instead.
final: _prev: {
  xn4n =
    let
      packages = mkPackagesFor final;
    in
    packages // aliasesFor packages;
}
