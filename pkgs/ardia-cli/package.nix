{
  lib,
  stdenvNoCC,
  fetchurl,
  autoPatchelfHook,
}:
let
  sources = builtins.fromJSON (builtins.readFile ./sources.json);
  source = sources.sources.${stdenvNoCC.hostPlatform.system};
in
stdenvNoCC.mkDerivation {
  pname = "ardia-cli";
  version = sources.version;

  src = fetchurl { inherit (source) url hash; };

  nativeBuildInputs = lib.optionals stdenvNoCC.hostPlatform.isElf [ autoPatchelfHook ];

  dontConfigure = true;
  dontBuild = true;
  # stripでBun以外が削除されるため無効化
  dontStrip = true;
  # ad-hoc署名を維持
  dontFixup = stdenvNoCC.hostPlatform.isDarwin;

  # ardiaはbin/ardia-core・libexec/esbuildを自身からの相対パスで起動するため、配布物の配置を維持
  installPhase = ''
    runHook preInstall
    mkdir -p "$out/libexec/ardia-cli" "$out/bin"
    cp -R bin libexec "$out/libexec/ardia-cli/"
    ln -s ../libexec/ardia-cli/bin/ardia "$out/bin/ardia"
    runHook postInstall
  '';

  passthru.updateScript = ./update.sh;

  meta = {
    description = "Command line tool to control the Ardia browser";
    homepage = "https://docs.ardia.dev/cli";
    license = lib.licenses.asl20;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = lib.attrNames sources.sources;
    mainProgram = "ardia";
  };
}
