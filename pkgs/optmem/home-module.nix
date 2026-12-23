self:
{
  config,
  lib,
  pkgs,
  ...
}:

# `memo` on PATH and the directory its memory lives in. Neither the memory nor
# an agent's instructions are written: `memo init` does the first, and prints
# the second to copy.
let
  cfg = config.programs.optmem;
  # The variable is set in `memo` itself, so that an agent started outside a
  # login shell finds the same memory. One already set still wins.
  package =
    if cfg.memoryDir == null then
      cfg.package
    else
      pkgs.symlinkJoin {
        inherit (cfg.package) name;
        # Without the package's meta: its unfree license would have the
        # configuration's nixpkgs refuse the wrapper.
        meta.mainProgram = "memo";
        paths = [ cfg.package ];
        nativeBuildInputs = [ pkgs.makeWrapper ];
        # `memo` itself on its PATH too: else it prints the wrapped script's
        # path, which skips the variable.
        postBuild = ''
          wrapProgram "$out/bin/memo" \
            --set-default MEMORY_DIR ${lib.escapeShellArg cfg.memoryDir} \
            --suffix PATH : "$out/bin"
        '';
      };
in
{
  options.programs.optmem = {
    enable = lib.mkEnableOption "OptMem, an append-only memory for AI agents";
    package = lib.mkOption {
      type = lib.types.package;
      default = self.packages.${pkgs.stdenv.hostPlatform.system}.optmem;
      defaultText = lib.literalExpression "pkgs.xn4n.optmem";
      description = "The OptMem package.";
    };
    memoryDir = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = lib.literalExpression ''"''${config.xdg.dataHome}/optmem"'';
      description = ''
        The memory's directory (`MEMORY_DIR`). `null` leaves OptMem's default,
        `~/.optmem/memory`. Changing it does not move an existing memory.
      '';
    };
  };

  config = lib.mkIf cfg.enable { home.packages = [ package ]; };
}
