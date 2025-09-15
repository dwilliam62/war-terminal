{
  description = "Current Warp Terminal packaging for NixOS";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, flake-utils }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = nixpkgs.legacyPackages.${system};
      in
      {
        packages = {
          default = pkgs.callPackage ./warp/package.nix { };
          warp-terminal-current = pkgs.callPackage ./warp/package.nix { };
        };
        
        # Provide the package.nix for external consumption
        overlays.default = final: prev: {
          warp-terminal-current = prev.callPackage ./warp/package.nix { };
        };

        # Development shell for testing and updates
        devShells.default = pkgs.mkShell {
          buildInputs = with pkgs; [
            curl
            jq
            cacert
            nix
            moreutils
          ];
          shellHook = ''
            echo "Warp Terminal Current - Development Shell"
            echo "Available scripts:"
            echo "  ./warp/update.sh     - Update versions.json"  
            echo "  ./warp/warp-latest.sh - Update and verify hashes"
            echo ""
          '';
        };

        # Apps for easy execution
        apps = {
          update = {
            type = "app";
            program = "${pkgs.writeShellScript "warp-update" ''
              cd ${self}
              exec ./warp/warp-latest.sh
            ''}";
          };
        };
      });
}
