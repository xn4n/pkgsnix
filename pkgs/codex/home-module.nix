self:
{
  config,
  lib,
  pkgs,
  ...
}:

# Extends Home Manager's own programs.codex (settings, AGENTS.md, skills and
# the rest stay its options): this flake's codex as the default package, and
# the app-server daemon pinned to it declaratively.
let
  cfg = config.programs.codex;
  # The directory Home Manager's programs.codex writes config.toml to, and
  # sets CODEX_HOME to when it isn't ~/.codex.
  codexHome =
    if config.home.preferXdgDirectories then
      lib.removePrefix "${config.home.homeDirectory}/" "${config.xdg.configHome}/codex"
    else
      ".codex";
in
{
  options.programs.codex.pinAppServerDaemon = lib.mkOption {
    type = lib.types.bool;
    default = cfg.enable;
    defaultText = lib.literalExpression "config.programs.codex.enable";
    description = ''
      Pin the shared app-server daemon to the selected Codex package.
      This can be enabled separately when the CLI is installed in
      home.packages and config.toml is managed outside programs.codex.
    '';
  };

  config = lib.mkMerge [
    { programs.codex.package = lib.mkDefault self.packages.${pkgs.stdenv.hostPlatform.system}.codex; }

    # `codex app-server daemon` runs `current` and keeps it updated unless it
    # names a package; linked to the store, it runs this package and never
    # downloads one. Only for packages that say where (this flake's).
    (lib.mkIf (cfg.pinAppServerDaemon && cfg.package != null && cfg.package ? appServerDaemon) {
      home.file."${codexHome}/packages/app-server-daemon/current".source = cfg.package.appServerDaemon;
    })
    (lib.mkIf (cfg.enable && cfg.package != null && cfg.package ? appServerDaemon) {
      # CLI config overrides force embedded mode instead of the shared server.
      # Keep these defaults in config.toml, where user settings can override them.
      programs.codex.settings = {
        check_for_update_on_startup = lib.mkDefault false;
        analytics.enabled = lib.mkDefault false;
      };
    })
  ];
}
