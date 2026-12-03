# Upstream's Home Manager module from the pinned release's flake
# (programs.rex, services.rex), unchanged. Its `package` options default to
# self.packages.<system>.rex, which is this flake's.
self: import "${import ./upstream.nix}/home-manager-module.nix" self
