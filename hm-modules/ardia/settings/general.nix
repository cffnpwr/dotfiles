{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib) types;

  setting = import ../schema.nix {
    inherit lib pkgs;
    inherit (config.programs.ardia) package;
  };
  cfg = config.programs.ardia.general;
in
{
  options.programs.ardia.general = {
    startupAndQuitting = setting.schemaOptions {
      restoreSession = "Keep windows and tabs when Ardia quits.";
      restoreTabsUnloaded = "Open a new tab at launch and load the restored tabs only when they are selected.";
      warnBeforeQuitting = "Ask before quitting with ⌘Q.";
      warnBeforeClosingWindow = "Ask before closing a window with several tabs.";
      warnBeforeClosingLastTab = "Ask before closing the last tab in a profile.";
      warnBeforeClosingTabGroup = "Ask before closing a tab group.";
      warnBeforeMovingTabsToProfile = "Ask before moving tabs to another profile.";
    };

    webEngine.engineMode =
      setting.unset
        (types.enum [
          "automatic"
          "chromium"
          "webkit"
        ])
        "How the engine that opens a page is chosen. `automatic` follows `pageEngine`, `websiteEngines`, and `protectedVideoInWebKit`.";

    language = setting.schemaOptions {
      language = "Language of Ardia's menus, settings and sidebar.";
    };

    downloads = setting.schemaOptions {
      separateDownloadFolders = "Use a separate downloads folder for each profile.";
    };
  };

  config.programs.ardia.intermediate = {
    config = setting.schemaValues [
      cfg.startupAndQuitting
      cfg.language
      cfg.downloads
    ];
    state.sessionSettings = {
      inherit (cfg.webEngine) engineMode;
    };
  };
}
