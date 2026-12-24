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
# nixpkgsのkeyguardはLinuxだけが対象なので配布元のバイナリから導入
stdenvNoCC.mkDerivation {
  pname = "keyguard-bin";
  version = sources.version;

  src = fetchurl { inherit (source) url hash; };

  nativeBuildInputs = [ _7zz ];

  sourceRoot = "Keyguard/Keyguard.app";

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/Applications/Keyguard.app"
    cp -R . "$out/Applications/Keyguard.app"
    runHook postInstall
  '';

  passthru.updateScript = ./update.sh;

  meta = {
    description = "Third-party client for the Bitwarden platform and KeePass databases";
    homepage = "https://github.com/AChep/keyguard-app";
    changelog = "https://github.com/AChep/keyguard-app/releases/tag/${sources.tag}";
    license = lib.licenses.unfree;
    sourceProvenance = [
      lib.sourceTypes.binaryBytecode
      lib.sourceTypes.binaryNativeCode
    ];
    platforms = lib.attrNames sources.sources;
  };
}
