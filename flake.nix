{
  description = "forge — NixOS module for metacraft multi-agent deployment";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    mercury = {
      url = "github:gudnuf/mercury";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, mercury, ... }:
    let
      supportedSystems = [ "x86_64-linux" "aarch64-linux" ];
      forAllSystems = nixpkgs.lib.genAttrs supportedSystems;
    in
    {
      nixosModules.default = { config, lib, pkgs, ... }: {
        imports = [
          (import ./modules/mercury.nix { mercuryFlake = mercury; })
          (import ./modules/forge.nix { mercuryFlake = mercury; })
          ./modules/claude.nix
        ];
      };

      devShells = forAllSystems (system:
        let pkgs = nixpkgs.legacyPackages.${system};
        in {
          default = pkgs.mkShell {
            buildInputs = [ mercury.packages.${system}.default ];
          };
        }
      );
    };
}
