# forge

NixOS module for deploying the metacraft multi-agent system. One flake, multiple Discord servers, each with its own agents and Mercury channels.

## Deploy

Add forge to your NixOS flake:

```nix
{
  inputs.forge.url = "github:gudnuf/forge";

  outputs = { self, nixpkgs, forge, ... }: {
    nixosConfigurations.myhost = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        forge.nixosModules.default
        {
          services.mercury.enable = true;

          services.forge = {
            enable = true;
            workspaces = {
              damsac = {
                discordBotTokenFile = "/run/secrets/discord-bot-token";
                claudeMd = ./servers/damsac/CLAUDE.md;  # optional
              };
            };
          };
        }
      ];
    };
  };
}
```

This creates:

```
/srv/forge/
├── CLAUDE.md              # Global craft file (metacraft vocabulary)
├── settings.json          # Claude Code settings for forge agents
└── servers/
    └── damsac/
        ├── .envrc         # use flake
        ├── .discord-bot-token -> /run/secrets/discord-bot-token
        ├── CLAUDE.md      # Server-specific (if provided)
        ├── memory/
        │   └── MEMORY.md
        └── agents/        # Agent state dirs created by launch-agent
```

## Add a Workspace

Add an entry to `services.forge.workspaces`:

```nix
services.forge.workspaces.newserver = {
  discordBotTokenFile = "/run/secrets/newserver-discord-token";
};
```

Rebuild. The directory structure is created automatically.

## Launch an Agent

```bash
launch-agent <identity> <discord-channel-id> [--server <workspace-name>]
```

Examples:

```bash
launch-agent keeper:damsac 1234567890 --server damsac
launch-agent worker:auth 9876543210 --server damsac
```

This:
1. Creates agent state dir at `/srv/forge/servers/<server>/agents/<identity>/`
2. Copies the bot token from the workspace
3. Writes `access.json` with the channel ID
4. Subscribes to Mercury channels (`status` + identity-specific)
5. Announces on Mercury
6. Launches Claude Code with `DISCORD_STATE_DIR` set

## Mercury Bridges

Route Mercury channels to Discord via webhooks:

```nix
services.mercury = {
  enable = true;
  bridges.status-feed = {
    filter = "*";
    discordWebhookUrlFile = "/run/secrets/discord-webhook-url";
  };
};
```

## Workspace Flake Template

For per-workspace dev shells with Mercury on PATH:

```bash
cp templates/workspace-flake.nix /srv/forge/servers/<name>/flake.nix
# Edit MERCURY_IDENTITY and MERCURY_DEFAULT_CHANNELS
cd /srv/forge/servers/<name> && direnv allow
```

## Dev Shell

```bash
nix develop  # Mercury on PATH
```
