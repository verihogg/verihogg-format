{
  stdenv,
  lib,
  gtest,
  cmake,
  ninja,
  pkg-config,
  microsoft-gsl,
  sv-lang,
  cli11,
  yaml-cpp,
  valijson,
  scr1 ? null,
  sourceId,
  picosha2Headers,
}:
stdenv.mkDerivation {
  pname = "verihogg-format";
  version = "0.1.0";
  src = ../.;
  doCheck = true;
  cmakeFlags = [ "-DVHG_BUILD_ID=${sourceId}" ];

  meta = {
    description = "SystemVerilog formatter powered by Slang";
    license = lib.licenses.mit;
    platforms = lib.platforms.all;
  };

  nativeBuildInputs = [
    cmake
    ninja
    pkg-config
  ];

  nativeCheckInputs = [
    gtest
  ];

  buildInputs = [
    sv-lang
    microsoft-gsl
    cli11
    yaml-cpp
    valijson
    picosha2Headers
  ]
  ++ sv-lang.buildInputs;

  preConfigure = lib.optionalString (scr1 != null) ''
    export SCR1_ROOT=${scr1}
  '';
}
