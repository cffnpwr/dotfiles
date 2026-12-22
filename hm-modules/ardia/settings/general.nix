{
  config,
  lib,
  pkgs,
  ...
}:
let
  setting = import ../schema.nix { inherit lib pkgs; };
  cfg = config.programs.ardia.general;
in
{
  options.programs.ardia.general = {
    startupAndQuitting = setting.schemaOptions {
      warnBeforeQuitting = "Ask before quitting with ⌘Q.";
    };
  };

  config.programs.ardia.intermediate = {
    config = setting.schemaValues [
      cfg.startupAndQuitting
    ];
  };
}
