{
  stdenvNoCC,
  fetchurl,
  tinycast,
}:
let
  sources = builtins.fromJSON (builtins.readFile ./sources.json);
  source = sources.sources.${stdenvNoCC.hostPlatform.system};
in
# nixpkgsのtinycastのversionとsrcを上書き
tinycast.overrideAttrs (previousAttrs: {
  inherit (sources) version;
  src = fetchurl { inherit (source) url hash; };
  passthru = previousAttrs.passthru // {
    updateScript = ./update.sh;
  };
})
