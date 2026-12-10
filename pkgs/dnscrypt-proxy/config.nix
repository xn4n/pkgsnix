{
  lib,
  pkgs,
  package,
  cfg,
  cacheDirectory,
}:

let
  build = pkgs.buildPackages;
  settings = (pkgs.formats.json { }).generate "dnscrypt-proxy-settings.json" cfg.settings;
  example = "${package}/share/dnscrypt-proxy/example-dnscrypt-proxy.toml";
in
pkgs.runCommand "dnscrypt-proxy.toml" { } ''
  echo '{}' > defaults.json
  if [ "${lib.boolToString cfg.upstreamDefaults}" = true ]; then
    ${build.remarshal}/bin/toml2json ${example} > defaults.json
  fi

  # Upstream resolves relative paths next to the TOML in the read-only store.
  ${build.jq}/bin/jq -s --arg cache ${lib.escapeShellArg cacheDirectory} '
    (.[0] * .[1]) |
    if has("sources") then
      .sources |= map_values(
        if ((.cache_file // "") | (length > 0 and (startswith("/") | not)))
        then .cache_file |= ($cache + "/" + .)
        else .
        end
      )
    else .
    end
  ' defaults.json ${settings} > config.json
  ${build.remarshal}/bin/json2toml < config.json > "$out"
''
