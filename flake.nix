{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs?ref=nixos-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";
    systems.url = "github:nix-systems/default";
    flake-compat = {
      url = "github:NixOS/flake-compat";
      flake = false;
    };
    scr1 = {
      url = "github:syntacore/scr1";
      flake = false;
    };
    picosha2 = {
      url = "github:okdshin/PicoSHA2";
      flake = false;
    };
  };

  outputs =
    inputs@{
      self,
      nixpkgs,
      flake-parts,
      systems,
      scr1,
      picosha2,
      ...
    }:
    flake-parts.lib.mkFlake { inputs = inputs // { }; } {
      systems = import systems;
      perSystem =
        { self', pkgs, ... }:
        let
          picosha2Headers = pkgs.runCommand "picosha2-headers" { } ''
            install -Dm444 ${picosha2}/picosha2.h $out/include/picosha2.h
            install -Dm444 ${picosha2}/LICENSE $out/share/licenses/picosha2/LICENSE
          '';
          # A clean Git flake is identified by its revision. dirtyRev only
          # marks HEAD as dirty, so local edits also need a content fingerprint.
          # narHash covers the source snapshot Nix actually builds (untracked
          # Git files are excluded). Legacy flake-compat archives have neither
          # revision nor narHash; their immutable store path identifies contents.
          sourceHash = self.narHash or (builtins.hashString "sha256" (toString self.outPath));
          sourceId = self.rev or "${self.dirtyRev or "source"}-${sourceHash}";
          extraArgs = { inherit scr1 sourceId picosha2Headers; };
        in
        {
          packages.default = self'.packages.verihogg-format;
          packages.verihogg-format = pkgs.callPackage ./nix/default.nix extraArgs;

          packages.cross-x86_64-windows-mingw = pkgs.callPackage ./nix/cross-mingw-x86_64.nix extraArgs;
          packages.static = pkgs.pkgsStatic.callPackage ./nix/default.nix extraArgs;

          devShells.default = pkgs.mkShell {
            buildInputs =
              self'.packages.default.buildInputs
              ++ self'.packages.default.nativeBuildInputs
              ++ [ pkgs.llvmPackages_22.clang-tools ];

            shellHook = ''
              export SCR1_ROOT=${scr1}
            '';
          };
        };
    };
}
