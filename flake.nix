{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs?ref=nixos-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";
    systems.url = "github:nix-systems/default";
    flake-compat = {
      url = "github:NixOS/flake-compat";
      flake = false;
    };
  };

  outputs =
    inputs@{
      self,
      nixpkgs,
      flake-parts,
      systems,
      ...
    }:
    flake-parts.lib.mkFlake { inputs = inputs // { }; } {
      systems = import systems;
      perSystem =
        { self', pkgs, ... }:
        let
          # A clean Git flake is identified by its revision. dirtyRev only
          # marks HEAD as dirty, so local edits also need a content fingerprint.
          # narHash covers the source snapshot Nix actually builds (untracked
          # Git files are excluded). Legacy flake-compat archives have neither
          # revision nor narHash; their immutable store path identifies contents.
          sourceHash = self.narHash or (builtins.hashString "sha256" (toString self.outPath));
          sourceId = self.rev or "${self.dirtyRev or "source"}-${sourceHash}";
          pkgs' = pkgs.appendOverlays [
            (
              final: prev:
              let
                nv-sources = import ./_sources/generated.nix {
                  inherit (final)
                    fetchgit
                    fetchurl
                    fetchFromGitHub
                    dockerTools
                    ;
                };
              in
              {
                picosha2 = final.callPackage ./nix/picosha2.nix { inherit (nv-sources.picosha2) src; };
                scr1 = nv-sources.scr1.src;
                verihogg-format = pkgs'.callPackage ./nix/default.nix { inherit sourceId; };
              }
            )
          ];
        in
        {
          packages = {
            default = self'.packages.verihogg-format;
            inherit (pkgs') verihogg-format;

            cross-x86_64-windows-mingw = pkgs'.callPackage ./nix/cross-mingw-x86_64.nix { };
            static = pkgs'.pkgsStatic.verihogg-format;
          };

          devShells.default = pkgs.mkShell {
            buildInputs =
              self'.packages.default.buildInputs
              ++ self'.packages.default.nativeBuildInputs
              ++ [ pkgs.llvmPackages_22.clang-tools ];

            shellHook = ''
              export SCR1_ROOT=${pkgs'.scr1}
            '';
          };
        };
    };
}
