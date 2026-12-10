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
  build = pkgs.buildPackages;
  jsonFormat = pkgs.formats.json { };
  settings = jsonFormat.generate "dnscrypt-proxy-settings.json" cfg.settings;
  example = "${package}/share/dnscrypt-proxy/example-dnscrypt-proxy.toml";
in
{
  # Keep NixOS's native systemd unit, hardening and resolver options.
  config = lib.mkIf cfg.enable {
    services.dnscrypt-proxy = {
      package = lib.mkDefault package;

      # The native module reads the example from nixpkgs. Pair the pinned
      # binary with its own example when this module selects the package.
      configFile = lib.mkIf (cfg.package == package) (
        lib.mkDefault (
          pkgs.runCommand "dnscrypt-proxy.toml" { } ''
            echo '{}' > defaults.json
            if [ "${lib.boolToString cfg.upstreamDefaults}" = true ]; then
              ${build.remarshal}/bin/toml2json ${example} > defaults.json
            fi

            # Upstream resolves relative paths next to the TOML in the
            # read-only store. The native unit owns a writable cache dir.
            ${build.jq}/bin/jq -s '
              (.[0] * .[1]) |
              if has("sources") then
                .sources |= map_values(
                  if ((.cache_file // "") | (length > 0 and (startswith("/") | not)))
                  then .cache_file |= ("/var/cache/dnscrypt-proxy/" + .)
                  else .
                  end
                )
              else .
              end
            ' defaults.json ${settings} > config.json
            ${build.remarshal}/bin/json2toml < config.json > "$out"
          ''
        )
      );
    };
  };
}
