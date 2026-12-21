{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib) mkOption types;

  setting = import ../schema.nix { inherit lib pkgs; };

  cfg = config.programs.ardia.advanced;
  inherit (cfg.browsing) chromiumSettings;

  fontFamilyOption =
    genericFamily:
    mkOption {
      type = types.attrsOf types.str;
      default = { };
      example = {
        Jpan = "Koruri";
      };
      description = "Font family used for ${genericFamily}, keyed by ISO 15924 script code.";
    };
in
{
  options.programs.ardia.advanced = {
    browsing.chromiumSettings = {
      doNotTrack = setting.unset types.bool "Send Do Not Track requests.";
      fonts = {
        sansSerif = fontFamilyOption "`sans-serif`";
        fixed = fontFamilyOption "`monospace`";
      };
    };

    commandLineAndAutomation.cliControl = setting.unset types.bool "Accept control from programs such as the `ardia` command.";
  };

  config.programs.ardia.intermediate.state = {
    sessionSettings = {
      inherit (cfg.commandLineAndAutomation) cliControl;
    };
    preferences = {
      enable_do_not_track = chromiumSettings.doNotTrack;
      webkit.webprefs.fonts = lib.filterAttrs (_: families: families != { }) {
        inherit (chromiumSettings.fonts) fixed;

        sansserif = chromiumSettings.fonts.sansSerif;
      };
    };
  };
}
