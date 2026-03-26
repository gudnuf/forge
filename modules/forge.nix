{ mercuryFlake }:

{ config, lib, pkgs, ... }:

let
  cfg = config.services.forge;
  mercuryPkg = mercuryFlake.packages.${pkgs.system}.default;

  workspaceType = lib.types.submodule {
    options = {
      discordBotTokenFile = lib.mkOption {
        type = lib.types.str;
        description = "Path to file containing Discord bot token.";
        example = "/run/secrets/discord-token";
      };

      claudeMd = lib.mkOption {
        type = lib.types.nullOr lib.types.path;
        default = null;
        description = "Optional server-specific CLAUDE.md to deploy.";
      };
    };
  };

  launchAgent = pkgs.writeShellApplication {
    name = "launch-agent";
    runtimeInputs = [ mercuryPkg pkgs.jq ];
    text = builtins.readFile ../scripts/launch-agent;
  };
in
{
  options.services.forge = {
    enable = lib.mkEnableOption "Forge multi-agent workspace";

    baseDir = lib.mkOption {
      type = lib.types.str;
      default = "/srv/forge";
      description = "Base directory for forge workspaces.";
    };

    workspaces = lib.mkOption {
      type = lib.types.attrsOf workspaceType;
      default = { };
      description = "Workspace configurations, keyed by server name.";
      example = lib.literalExpression ''
        {
          damsac = {
            discordBotTokenFile = "/run/secrets/discord-token";
            claudeMd = ./servers/damsac/CLAUDE.md;
          };
        }
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ launchAgent ];

    systemd.tmpfiles.rules =
      [
        "d ${cfg.baseDir} 0755 root root - -"
        "d ${cfg.baseDir}/servers 0755 root root - -"
      ]
      ++ lib.concatMap
        (name: [
          "d ${cfg.baseDir}/servers/${name} 0755 root root - -"
          "d ${cfg.baseDir}/servers/${name}/agents 0755 root root - -"
          "d ${cfg.baseDir}/servers/${name}/memory 0755 root root - -"
        ])
        (lib.attrNames cfg.workspaces);

    system.activationScripts.forge-workspaces = lib.stringAfter [ "etc" ] (
      let
        workspaceSetup = lib.concatStringsSep "\n" (lib.mapAttrsToList (name: ws:
          let dir = "${cfg.baseDir}/servers/${name}";
          in ''
            # ${name}: .envrc
            cat > "${dir}/.envrc" << 'EOF'
            use flake
            EOF

            # ${name}: MEMORY.md (preserve existing)
            if [ ! -f "${dir}/memory/MEMORY.md" ]; then
              cat > "${dir}/memory/MEMORY.md" << 'EOF'
            # Memory Index
            EOF
            fi

            # ${name}: symlink bot token for launch-agent
            ln -sfn "${ws.discordBotTokenFile}" "${dir}/.discord-bot-token"

            ${lib.optionalString (ws.claudeMd != null) ''
              install -m 0644 ${ws.claudeMd} "${dir}/CLAUDE.md"
            ''}
          ''
        ) cfg.workspaces);
      in
      workspaceSetup
    );
  };
}
