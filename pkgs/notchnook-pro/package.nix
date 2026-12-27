{
  lib,
  stdenvNoCC,
  fetchurl,
  _7zz,
}:
let
  sources = builtins.fromJSON (builtins.readFile ./sources.json);
  source = sources.sources.${stdenvNoCC.hostPlatform.system};
in
stdenvNoCC.mkDerivation {
  pname = "notchnook-pro";
  version = sources.version;

  src = fetchurl { inherit (source) url hash; };

  nativeBuildInputs = [ _7zz ];

  sourceRoot = "NotchNook Pro/NotchNook Pro.app";

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/Applications/NotchNook Pro.app"
    cp -R . "$out/Applications/NotchNook Pro.app"
    runHook postInstall
  '';

  passthru.updateScript = ./update.sh;

  meta = {
    description = "Hub for music, calendar, files and AI agents in the MacBook notch";
    homepage = "https://getnotchnook.com/";
    changelog = "https://lo.cafe/changelog/";
    license = lib.licenses.unfree;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = lib.attrNames sources.sources;
  };
}
