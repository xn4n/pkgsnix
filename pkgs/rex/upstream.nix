# Upstream's Nix flake for the pinned release (hashes.json), unpacked at
# evaluation time for its modules: `imports` cannot depend on `pkgs`, so
# the modules can't use the package's fetchzip. The same pin, so the same
# store path.
let
  pin = (builtins.fromJSON (builtins.readFile ./hashes.json)).flake;
in
builtins.fetchTarball {
  inherit (pin) url;
  sha256 = pin.hash;
}
