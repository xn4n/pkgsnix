{
  lib,
  pkgs,
  package,
  config,
}:

let
  cfg = config.services.dnscrypt-proxy;
  isDarwin = pkgs.stdenv.hostPlatform.isDarwin;
  daemon = config.launchd.daemons.dnscrypt-proxy;
  unit = config.systemd.services.dnscrypt-proxy.serviceConfig;
  command = "${lib.getExe package} -config ${cfg.configFile}";
  configArgument = lib.escapeShellArg (toString cfg.configFile);
  darwinCommand = "${lib.getExe package} -config ${configArgument}";
  cacheDirectory = if isDarwin then "/var/lib/dnscrypt-proxy" else "/var/cache/dnscrypt-proxy";
  nativeServiceUsesPackage =
    if isDarwin then
      daemon.serviceConfig.UserName == "_dnscrypt-proxy"
      && daemon.serviceConfig.KeepAlive
      && lib.hasInfix (builtins.unsafeDiscardStringContext darwinCommand) daemon.script
    else
      unit.CacheDirectory == "dnscrypt-proxy" && unit.ExecStart == command;
in
assert cfg.package == package;
assert nativeServiceUsesPackage;
pkgs.runCommand "dnscrypt-proxy-service-config" { } ''
  ${pkgs.remarshal}/bin/toml2json ${cfg.configFile} |
    ${pkgs.jq}/bin/jq --arg cache ${lib.escapeShellArg cacheDirectory} -e '
      .listen_addresses == ["127.0.0.1:53"] and
      .sources["public-resolvers"].refresh_delay == 48 and
      .sources["public-resolvers"].cache_file == ($cache + "/public-resolvers.md") and
      .sources.relays.cache_file == ($cache + "/relays.md")
    ' >/dev/null
  touch "$out"
''
