{
  config,
  lib,
  pkgs,
  ...
}:
let
  setting = import ../schema.nix { inherit lib pkgs; };
  cfg = config.programs.ardia.tabs;
in
{
  options.programs.ardia.tabs = {
    layout = setting.schemaOptions {
      autoHideTabs = "Hide the tabs until the pointer reaches the edge of the window.";
    };

    tabsAndTopApps = setting.schemaOptions {
      balancedTopApps = "Grow Top Apps as the sidebar widens, up to four per row.";
      autoPictureInPicture = "Switch to Picture in Picture automatically.";
    };

    newTabs = setting.schemaOptions {
      newTabOpens = "What a new tab opens: the New Tab page (`page`) or the command bar (`commandBar`).";
      newTabPosition = "Where new tabs are added in the tab list.";
      newTabButtonPosition = null;
    };
  };

  config.programs.ardia.intermediate = {
    config = setting.schemaValues [
      cfg.layout
      cfg.tabsAndTopApps
      cfg.newTabs
    ];
  };
}
