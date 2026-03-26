{ mercuryFlake }:

{ config, lib, pkgs, ... }:

let
  cfg = config.services.mercury;
  mercuryPkg = mercuryFlake.packages.${pkgs.system}.default;
in
{
  options.services.mercury = {
    enable = lib.mkEnableOption "Mercury message bus";

    package = lib.mkOption {
      type = lib.types.package;
      default = mercuryPkg;
      defaultText = lib.literalExpression "mercury.packages.\${system}.default";
      description = "Mercury package to use.";
    };

    dataDir = lib.mkOption {
      type = lib.types.str;
      default = "/var/lib/mercury";
      description = "Directory for Mercury's SQLite database.";
    };

    bridges = lib.mkOption {
      type = lib.types.attrsOf (lib.types.submodule {
        options = {
          filter = lib.mkOption {
            type = lib.types.str;
            description = "Channel glob pattern to match (e.g. '*' or 'status').";
            example = "*";
          };
          discordWebhookUrlFile = lib.mkOption {
            type = lib.types.str;
            description = "Path to file containing Discord webhook URL.";
          };
        };
      });
      default = { };
      description = "Declarative Mercury-to-Discord bridge routes via webhooks.";
    };

    mcp = {
      enable = lib.mkEnableOption "Mercury MCP server";

      port = lib.mkOption {
        type = lib.types.port;
        default = 3001;
        description = "Port for Mercury MCP server.";
      };
    };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ cfg.package ];

    systemd.tmpfiles.rules = [
      "d ${cfg.dataDir} 0755 root root - -"
    ];

    systemd.services.mercury = lib.mkIf cfg.mcp.enable {
      description = "Mercury MCP Server";
      wantedBy = [ "multi-user.target" ];
      after = [ "network.target" ];

      environment = {
        MERCURY_DATA_DIR = cfg.dataDir;
      };

      serviceConfig = {
        ExecStart = "${lib.getExe cfg.package} serve --port ${toString cfg.mcp.port}";
        Restart = "on-failure";
        RestartSec = 5;
        StateDirectory = "mercury";
        ReadWritePaths = [ cfg.dataDir ];
        ProtectSystem = "strict";
        ProtectHome = true;
        NoNewPrivileges = true;
        PrivateTmp = true;
      };
    };

    system.activationScripts.mercury-bridges = lib.mkIf (cfg.bridges != { }) (
      lib.stringAfter [ "etc" ] (
        lib.concatStringsSep "\n" (lib.mapAttrsToList (name: bridge: ''
          WEBHOOK_URL=$(cat "${bridge.discordWebhookUrlFile}")
          ${lib.getExe cfg.package} route add \
            --name "${name}" \
            --filter "${bridge.filter}" \
            --target "discord:$WEBHOOK_URL" 2>/dev/null || true
        '') cfg.bridges)
      )
    );
  };
}
