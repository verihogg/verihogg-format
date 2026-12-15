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
          inherit (pkgs) lib;
          picosha2Headers = pkgs.runCommand "picosha2-headers" { } ''
            install -Dm444 ${picosha2}/picosha2.h $out/include/picosha2.h
            install -Dm444 ${picosha2}/LICENSE $out/share/licenses/picosha2/LICENSE
          '';
          # A clean Git flake is identified by its revision. dirtyRev only
          # marks HEAD as dirty, so local edits also need a content fingerprint.
          # narHash covers the source snapshot Nix actually builds (untracked
          # Git files are excluded). Legacy flake-compat archives have neither
          # revision nor narHash; their immutable store path identifies contents.
          sourceHash = self.narHash or (
            builtins.hashString "sha256" (toString self.outPath)
          );
          sourceId = self.rev or "${self.dirtyRev or "source"}-${sourceHash}";
        in
        {
          packages.default = self'.packages.verihogg-format;
          packages.verihogg-format = pkgs.stdenv.mkDerivation {
            pname = "verihogg-format";
            version = "0.1.0";
            src = ./.;
            doCheck = true;
            cmakeFlags = [ "-DVHG_BUILD_ID=${sourceId}" ];

            meta = {
              description = "SystemVerilog formatter powered by Slang";
              license = lib.licenses.mit;
              platforms = lib.platforms.linux;
            };

            nativeBuildInputs = with pkgs; [
              gtest
              cmake
              ninja
              pkg-config
              microsoft-gsl
            ];

            buildInputs =
              with pkgs;
              [
                sv-lang
                microsoft-gsl
                cli11
                yaml-cpp
                valijson
                picosha2Headers
              ]
              ++ sv-lang.buildInputs;

            preConfigure = ''
              export SCR1_ROOT=${scr1}
            '';
          };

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
