{ config, lib, pkgs, ... }:

let
  cfg = config.services.forge;
  claudeCfg = cfg.claude;

  globalClaudeMd = pkgs.writeText "forge-CLAUDE.md" (builtins.readFile ../CLAUDE.md);

  settingsJson = pkgs.writeText "forge-settings.json" (builtins.toJSON ({
    permissions = {
      allow = [
        "Bash(mercury *)"
        "Bash(jj *)"
        "mcp__mercury__*"
      ];
    };
  } // claudeCfg.extraSettings));
in
{
  options.services.forge.claude = {
    package = lib.mkOption {
      type = lib.types.nullOr lib.types.package;
      default = null;
      description = "Claude Code package. Set to null to skip installation (assumes already on PATH).";
    };

    extraSettings = lib.mkOption {
      type = lib.types.attrsOf lib.types.anything;
      default = { };
      description = "Additional Claude Code settings merged into the forge settings.json.";
    };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = lib.optional (claudeCfg.package != null) claudeCfg.package;

    system.activationScripts.forge-claude = lib.stringAfter [ "etc" ] ''
      install -m 0644 ${globalClaudeMd} ${cfg.baseDir}/CLAUDE.md
      install -m 0644 ${settingsJson} ${cfg.baseDir}/settings.json
    '';
  };
}
