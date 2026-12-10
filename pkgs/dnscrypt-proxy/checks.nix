{
  lib,
  pkgs,
  package,
  config,
}:

let
  cfg = config.services.dnscrypt-proxy;
  service = config.systemd.services.dnscrypt-proxy.serviceConfig;
in
assert cfg.package == package;
assert service.CacheDirectory == "dnscrypt-proxy";
assert service.ExecStart == "${lib.getExe package} -config ${cfg.configFile}";
pkgs.runCommand "dnscrypt-proxy-nixos-config" {
  nativeBuildInputs = [
    pkgs.jq
    pkgs.remarshal
  ];
} ''
  toml2json ${cfg.configFile} | jq -e '
    .listen_addresses == ["127.0.0.1:53"] and
    .sources["public-resolvers"].refresh_delay == 48 and
    .sources["public-resolvers"].cache_file == "/var/cache/dnscrypt-proxy/public-resolvers.md" and
    .sources.relays.cache_file == "/var/cache/dnscrypt-proxy/relays.md"
  ' >/dev/null
  touch "$out"
''
