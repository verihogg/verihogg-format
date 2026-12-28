{
  runCommand,
  src,
  lib,
}:
let
  pname = "picosha2";
  version = "${lib.removePrefix "v" src.rev}";
in
runCommand "${pname}-${version}" { inherit pname version; } ''
  install -Dm444 ${src}/picosha2.h $out/include/picosha2.h
  install -Dm444 ${src}/LICENSE $out/share/licenses/picosha2/LICENSE
''
