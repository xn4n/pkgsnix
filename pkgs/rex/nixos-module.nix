# Upstream's NixOS module from the pinned release's flake (services.rex,
# services.rex.loginServer), unchanged. Its `package` options default to
# self.packages.<system>.rex, which is this flake's.
self: import "${import ./upstream.nix}/nixos-module.nix" self
