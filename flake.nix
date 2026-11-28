{
  description = "Development environment";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    systems.url = "github:nix-systems/default";
  };

  outputs =
    {
      self,
      nixpkgs,
      systems,
    }:

    let
      inherit (nixpkgs) lib;

      eachSystem = lib.flip lib.mapAttrs (
        lib.genAttrs (import systems) (system: nixpkgs.legacyPackages.${system})
      );

      package = pkgs: pkgs.callPackage ./package.nix { version = self.shortRev or "latest"; };
    in

    {
      overlays.default = final: prev: {
        vimPlugins = prev.vimPlugins.extend (_: _: { alternaut-nvim = package final; });
      };

      packages = eachSystem (
        _: pkgs: rec {
          default = alternaut-nvim;
          alternaut-nvim = package pkgs;
        }
      );

      devShells = eachSystem (
        system: pkgs: rec {
          # For developing locally. Uses the system neovim.
          default = pkgs.mkShell {
            packages = [
              pkgs.just
              pkgs.lua-language-server
              pkgs.luajitPackages.luacheck
              pkgs.luajitPackages.vusted
              pkgs.nixfmt-rfc-style
              pkgs.stylua
              pkgs.treefmt
            ];
          };

          # For CI. Uses an unconfigured neovim package.
          ci = pkgs.mkShell {
            inputsFrom = [ default ];
            packages = [ pkgs.neovim ];
          };
        }
      );
    };
}
