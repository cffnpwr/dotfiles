{
  config,
  lib,
  pkgs,
  ...
}:
let
  setting = import ../schema.nix { inherit lib pkgs; };
  cfg = config.programs.ardia.shortcuts;
in
{
  options.programs.ardia.shortcuts = {
    clicks = setting.schemaOptions {
      peekModifier = "Modifier that opens a clicked link in Peek.";
    };
  };

  config.programs.ardia.intermediate = {
    config = setting.schemaValues [
      cfg.clicks
    ];
  };
}
