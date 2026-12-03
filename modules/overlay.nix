# darwinModules.default and nixosModules.default: the overlay
# (pkgs.xr3t.<name>) with every unfree package of this flake allowed.
# allowUnfreePackages merges as a list, so it adds to the configuration's own
# unfree packages and allowUnfreePredicate instead of replacing them.
self: {
  nixpkgs.overlays = [ self.overlays.default ];
  nixpkgs.config.allowUnfreePackages = self.lib.unfreePackages;
}
