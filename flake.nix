{
  description = "Prebuilt Semantic release binaries";

  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";

  outputs =
    { self, nixpkgs }:
    let
      inherit (nixpkgs) lib;
      # Written by Semantic's release script; do not edit by hand.
      release = lib.importJSON ./release.json;
      eachSystem = f: lib.mapAttrs (system: _: f system) release.archives;
    in
    {
      packages = eachSystem (system: rec {
        semantic = nixpkgs.legacyPackages.${system}.callPackage ./package.nix {
          inherit (release) version;
          archive = release.archives.${system};
        };
        default = semantic;
      });

      apps = eachSystem (system: rec {
        semantic = {
          type = "app";
          program = lib.getExe self.packages.${system}.semantic;
          meta.description = "Run the Semantic CLI and server";
        };
        default = semantic;
      });

      overlays.default = final: _prev: {
        semantic = self.packages.${final.stdenv.hostPlatform.system}.semantic;
      };
    };
}
