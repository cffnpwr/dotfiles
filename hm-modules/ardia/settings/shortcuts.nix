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
  cfg = config.programs.ardia.shortcuts;
in
{
  options.programs.ardia.shortcuts = {
    keyboard = setting.schemaOptions {
      shortcuts = null;
      mouseShortcuts = null;
      undoReopensClosedTab = "Reopen closed tabs with ⌘Z outside text fields.";
    };

    clicks = setting.schemaOptions {
      peekModifier = "Modifier that opens a clicked link in Peek.";
      splitLinkModifier = "Modifier that opens a clicked link in split view.";
      cmdClickCreatesTabGroup = "Put the background tab opened by ⌘-clicking a link in a tab group with the page the link was clicked on.";
      optShiftClickOpensInGroup = "Open the tab in a group with the current tab on ⌥⇧-click.";
      mouseGestures = "Run commands by holding the right mouse button and drawing on a page.";
      middleClickAutoscroll = "Scroll by pressing the middle mouse button on a page and moving the pointer. Takes effect after Ardia is restarted.";
    };
  };

  config.programs.ardia.intermediate = {
    config = setting.schemaValues [
      cfg.keyboard
      cfg.clicks
    ];
  };
}
