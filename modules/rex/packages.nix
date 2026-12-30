# This flake with the package upstream's modules look for,
# packages.<system>.rex: the app on macOS, which includes the server, and
# rex-server elsewhere.
self:
self
// {
  packages = builtins.mapAttrs (
    _: packages: packages // { rex = packages.rex-app or packages.rex-server; }
  ) self.packages;
}
