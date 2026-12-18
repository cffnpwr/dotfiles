{ lib, pkgs, ... }:
let
  inherit (lib) mkOption types;

  jsonType = (pkgs.formats.json { }).type;

  mkIntermediateOption =
    type: default:
    mkOption {
      inherit type default;
      internal = true;
      visible = false;
    };
in
{
  options.programs.ardia.intermediate = {
    # config.jsonのsettings
    config = mkIntermediateOption (types.attrsOf jsonType) { };

    # apply_stateが保存済みの状態へ反映する内容
    state = {
      sessionSettings = mkIntermediateOption (types.attrsOf jsonType) { };
      profiles = mkIntermediateOption (types.attrsOf jsonType) { };
      extensions = mkIntermediateOption (types.listOf jsonType) [ ];
      preferences = mkIntermediateOption jsonType { };
    };
  };
}
