self:
{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.services.dnscrypt-proxy;
  system = pkgs.stdenv.hostPlatform.system;
  package = self.packages.${system}.dnscrypt-proxy or pkgs.dnscrypt-proxy;
  cacheDirectory = config.users.users._dnscrypt-proxy.home;
  configFile = import ./config.nix {
    inherit
      lib
      pkgs
      package
      cfg
      cacheDirectory
      ;
  };
in
{
  options.services.dnscrypt-proxy = {
    upstreamDefaults = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to merge settings over the bundled release's example.";
    };
    configFile = lib.mkOption {
      type = lib.types.path;
      default = configFile;
      defaultText = lib.literalMD "TOML generated from the bundled example and the service settings";
      description = "Complete TOML configuration file, overriding the generated configuration.";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = system == "aarch64-darwin";
        message = "The pkgsnix dnscrypt-proxy module requires Apple Silicon macOS.";
      }
    ];
    services.dnscrypt-proxy.package = lib.mkDefault package;

    # Reuse nix-darwin's daemon, system account and logs. Only replace its
    # script so generated and explicitly provided config files both work.
    launchd.daemons.dnscrypt-proxy.script = lib.mkForce ''
      exec ${lib.getExe cfg.package} -config ${lib.escapeShellArg (toString cfg.configFile)}
    '';
  };
}
