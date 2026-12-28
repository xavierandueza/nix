{
  lib,
  stdenvNoCC,
  fetchurl,
  makeWrapper,
  nodejs_22,
  autoPatchelfHook,
  stdenv,
  libxcb,
  jit ? false,
}:
let
  version = "1.7.3";
  variants = {
    aarch64-darwin = if jit then "darwin-arm64-jit" else "darwin-arm64";
    # The regular x64 release requires AVX2; baseline works on both laptops.
    x86_64-linux = if jit then "linux-x64-jit" else "linux-x64-baseline";
  };
  variant = variants.${stdenvNoCC.hostPlatform.system};
  hashes = {
    darwin-arm64 = "sha256-oHoWrA62l+4BMdHA5g/dYD2JFmld8CFOczfVFL6tvJA=";
    darwin-arm64-jit = "sha256-ZVsvS4VBS6op0EDR0ulWZu19nx6qJdKzY4BApaNHa3U=";
    linux-x64-baseline = "sha256-HJ7MWBk+tNNebl0wYpjHsazx7aKTeKZMAuiX8YBCD4A=";
    linux-x64-jit = "sha256-8isQtrjBBNQXDbznk/BMG4NhE19q46CezGFO1NF/Q8E=";
  };
in
stdenvNoCC.mkDerivation {
  pname = "pi-bolt";
  inherit version;

  src = fetchurl {
    url = "https://github.com/opensec-git/Pi-Bolt/releases/download/pi-bolt-v${version}/pi-bolt-${variant}.tar.xz";
    hash = hashes.${variant};
  };

  nativeBuildInputs = [
    makeWrapper
  ]
  ++ lib.optionals stdenvNoCC.hostPlatform.isLinux [ autoPatchelfHook ];
  buildInputs = lib.optionals stdenvNoCC.hostPlatform.isLinux [
    stdenv.cc.cc.lib
    libxcb
  ];
  dontStrip = true;

  installPhase = ''
    runHook preInstall

    mkdir -p "$out/libexec/pi-bolt"
    cp -R . "$out/libexec/pi-bolt/"
    makeWrapper "$out/libexec/pi-bolt/pi" "$out/bin/pi-bolt" \
      --suffix PATH : ${lib.makeBinPath [ nodejs_22 ]} \
      --set PIBOLT_NO_AUTO_UPDATE 1
    ln -s pi-bolt "$out/bin/pi"

    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    HOME="$TMPDIR" "$out/bin/pi-bolt" --version | grep -F "Pi-Bolt ${version},"
  '';

  meta = {
    homepage = "https://github.com/opensec-git/Pi-Bolt";
    mainProgram = "pi-bolt";
    platforms = builtins.attrNames variants;
  };
}
