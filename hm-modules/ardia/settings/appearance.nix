{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib) mkOption types;

  setting = import ../schema.nix { inherit lib pkgs; };
  cfg = config.programs.ardia.appearance;
in
{
  options.programs.ardia.appearance = {
    themes = mkOption {
      type = types.attrsOf (pkgs.formats.json { }).type;
      default = { };
      example = {
        nord.dark.accent = "#88C0D0";
      };
      description = "Theme files keyed by name.";
    };

    theme = mkOption {
      type = types.nullOr (types.enum (lib.attrNames cfg.themes));
      default = null;
      description = "Name of the theme in `themes` to use. `null` uses Ardia's own look.";
    };

    look = setting.schemaOptions {
      adaptiveDarkMode = "Darken websites that have no dark theme of their own while Ardia is dark.";
      adaptTextToColor = "Switch sidebar text between black and white to suit the window background. When off, the theme's text colors are used.";
      extendWebsiteColor = "Extend the website color into the tab bar.";
    };

    switchingTabs = setting.schemaOptions {
      tabSwitcherOrder = "Order in which ⌃Tab goes through tabs: most recently used first (`recent`) or down the tab list (`inOrder`).";
    };

    toolbar = setting.schemaOptions {
      addressBar = "Where the address bar is placed: in the toolbar above the page, or in the sidebar above the tabs.";
      commandBarPlacement = "Where ⌘L opens the command bar: at the address (`field`) or in the center of the window (`centred`). With `centredOnClick`, clicking the address opens it in the center too.";
    };
  };

  config.programs.ardia.intermediate = {
    config = setting.schemaValues [
      cfg.look
      cfg.switchingTabs
      cfg.toolbar
    ];
  };
}
