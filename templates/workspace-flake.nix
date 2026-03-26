# Template flake for per-workspace directories.
# Copy this into a workspace's server directory and customize.
#
# Usage:
#   cp /srv/forge/templates/workspace-flake.nix /srv/forge/servers/<name>/flake.nix
#   cd /srv/forge/servers/<name> && direnv allow
{
  description = "Forge workspace";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    forge.url = "github:gudnuf/forge";
  };

  outputs = { self, nixpkgs, forge, ... }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      mercury = forge.inputs.mercury.packages.${system}.default;
    in
    {
      devShells.${system}.default = pkgs.mkShell {
        buildInputs = [ mercury ];

        shellHook = ''
          # Set these for your workspace:
          export MERCURY_IDENTITY="keeper:CHANGEME"
          export MERCURY_DEFAULT_CHANNELS="status,keeper.CHANGEME"

          echo "forge workspace active — identity: $MERCURY_IDENTITY"
        '';
      };
    };
}
