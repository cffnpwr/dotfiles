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
  cfg = config.programs.ardia.other;
in
{
  options.programs.ardia.other =
    setting.schemaOptions {
      mutedSites = null;
      adaptiveDarkModeSites = null;
      pageScrollBars = null;
      copyUrlHintsShown = null;
      unreadHiddenSites = null;
      neverTranslateSites = null;
      developerModeSites = null;
      sidebarMediaControls = null;
      sidebarWidth = null;
      extensionSidePanelWidth = null;
      bookmarksImportDismissed = null;
      adaptTextToColor = null;
      littleArdiaSize = null;
      commandBarStart = null;
      pressMotion = null;
      folderStyle = null;
      liveFolderIcon = null;
      readerTextSize = null;
      readerFont = null;
    }
    // {
      allowJavaScriptFromAppleEvents = setting.unset lib.types.bool "Accept JavaScript execution requested through Apple Events.";
    };

  config.programs.ardia.intermediate = {
    config = setting.schemaValues [
      cfg
    ];
    state.sessionSettings = {
      inherit (cfg) allowJavaScriptFromAppleEvents;
    };
  };
}
