{
  config,
  lib,
  pkgs,
  ...
}:
let
  setting = import ../schema.nix { inherit lib pkgs; };
  cfg = config.programs.ardia.appearance;
in
{
  options.programs.ardia.appearance = {
    look = setting.schemaOptions {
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
