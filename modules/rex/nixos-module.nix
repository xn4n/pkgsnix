# Upstream's NixOS module from the pinned release's flake (services.rex,
# services.rex.loginServer), unchanged. Its `package` options default to
# self.packages.<system>.rex: rex-server here (packages.nix).
self:
import "${import ../../pkgs/rex-server/upstream.nix}/nixos-module.nix" (import ./packages.nix self)
