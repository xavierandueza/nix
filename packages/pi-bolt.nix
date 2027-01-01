{
  lib,
  stdenvNoCC,
  symlinkJoin,
  makeWrapper,
  nodejs_22,
  inputs,
}:
let
  inherit (stdenvNoCC.hostPlatform) system isLinux;
  # The default x64 release requires AVX2; baseline works on both laptops.
  variant = if isLinux then "baseline" else "default";
  piBolt = inputs.pi-bolt.packages.${system}.${variant};
in
symlinkJoin {
  name = "pi-bolt-${piBolt.version}";
  paths = [ piBolt ];
  nativeBuildInputs = [ makeWrapper ];

  # Pi needs npm to install packages, and upstream only ships the `pi-bolt` command.
  postBuild = ''
    wrapProgram "$out/bin/pi-bolt" --suffix PATH : ${lib.makeBinPath [ nodejs_22 ]}
    ln -s pi-bolt "$out/bin/pi"
  '';

  meta = {
    inherit (piBolt.meta) homepage platforms;
    mainProgram = "pi-bolt";
  };
}
