self:
{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.services.dnscrypt-proxy;
  package = self.packages.${pkgs.stdenv.hostPlatform.system}.dnscrypt-proxy;
  configFile = import ./config.nix {
    inherit
      lib
      pkgs
      package
      cfg
      ;
    cacheDirectory = "/var/cache/dnscrypt-proxy";
  };
in
{
  # Keep NixOS's native systemd unit, hardening and resolver options.
  config = lib.mkIf cfg.enable {
    services.dnscrypt-proxy = {
      package = lib.mkDefault package;

      # Pair the binary with its own example rather than the nixpkgs one.
      configFile = lib.mkIf (cfg.package == package) (lib.mkDefault configFile);
    };
  };
}
