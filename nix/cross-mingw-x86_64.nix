{
  pkgsCross,
  scr1 ? null,
}:
let
  allowWindowsOverlay =
    pkgs:
    (
      final: prev:
      builtins.listToAttrs (
        map (pkg: {
          name = pkg;
          value = prev.${pkg}.overrideAttrs (prev: {
            meta = prev.meta // {
              platforms = prev.meta.platforms ++ final.lib.platforms.windows;
            };
          });
        }) pkgs
      )
    );
  overlays = [
    # All of those support Windows, but nixpkgs says they don't.
    # Might be worth creating upstream PRs, but right now I just want to make build work
    (allowWindowsOverlay [
      "mimalloc"
      "tomlplusplus"
      "cli11"
    ])
    (final: prev: {
      # slang compiles fmt's implementation into its own TU, which
      # clashes with fmt's dllimport annotations when fmt is shared.
      sv-lang = prev.sv-lang.override { fmt = final.fmt.override { enableShared = false; }; };
      tomlplusplus = prev.tomlplusplus.overrideAttrs (prev: {
        # Examples use <Windows.h>, mingw has <windows.h>
        mesonFlags = builtins.filter (flag: flag != "-Dbuild_examples=true") prev.mesonFlags;
        # Meson cross compilation support sucks
        postFixup = (prev.postFixup or "") + ''
          find $out -name 'tomlplusplusConfig.cmake' -exec \
            sed -i \
              -e "s|\''${PACKAGE_PREFIX_DIR}/$out|\''${PACKAGE_PREFIX_DIR}|g" \
              -e "s|\''${PACKAGE_PREFIX_DIR}/lib/\([^/\"]*\.dll\)|\''${PACKAGE_PREFIX_DIR}/bin/\1|g" \
              {} +
        '';
      });
    })
  ];
in
(pkgsCross.mingw-ucrt-x86_64.appendOverlays overlays).callPackage ./default.nix {
  inherit scr1;
}
