{
  config,
  lib,
  pkgs,
  ...
}:
let
  setting = import ../schema.nix {
    inherit lib pkgs;
    inherit (config.programs.ardia) package;
  };
  cfg = config.programs.ardia.automations;
in
{
  options.programs.ardia.automations = {
    calendar = setting.schemaOptions {
      autoGroupMeetingTabs = null;
    };
  };

  config.programs.ardia.intermediate = {
    config = setting.schemaValues [
      cfg.calendar
    ];
  };
}
