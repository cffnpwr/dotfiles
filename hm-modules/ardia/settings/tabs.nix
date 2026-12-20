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
  cfg = config.programs.ardia.tabs;
in
{
  options.programs.ardia.tabs = {
    layout = setting.schemaOptions {
      tabLayout = "Where tabs are shown: a vertical sidebar (`sidebar`) or a horizontal row (`top`).";
      autoHideTabs = "Hide the tabs until the pointer reaches the edge of the window.";
      sidebarSide = "Side of the window on which the sidebar is placed.";
      showSidebarButton = "Show the Hide Tabs button in the sidebar.";
      showClearButton = "Show the Clear button in the sidebar.";
      hideToolbarWhileScrolling = "Shrink the toolbar to a strip while the page is scrolled down.";
      tabStripMode = "Style of the tabs when they are shown across the top.";
    };

    tabsAndTopApps = setting.schemaOptions {
      showUnreadCounts = "Show unread counts on tabs.";
      showTopAppBadges = "Show playing or muted badges on Top Apps.";
      fadeUnloadedTabs = "Fade unloaded tabs.";
      strikeSleepingTabs = "Strike through sleeping tabs.";
      pinnedTabsReopenAtPinnedUrl = "Reopen closed pinned tabs at their pinned URL. When off, they come back on the last page they showed.";
      closedTopAppTiles = "Draw tiles for Top Apps that are not open. When off, they show a faded icon.";
      balancedTopApps = "Grow Top Apps as the sidebar widens, up to four per row.";
      topAppFolders = "Make a folder when one Top App is held over another.";
      tabReorderHaptics = "Give haptic feedback when tabs are reordered.";
      swipeBetweenTabs = "Swipe to move between tabs.";
      showTabHoverMenu = "Show the tab hover menu.";
      showFullUrlInTabHoverMenu = "Show the full address in the tab hover menu.";
      autoPictureInPicture = "Switch to Picture in Picture automatically.";
      playingNowAcrossProfiles = "Show media playing in one profile in the sidebar of every profile.";
      videoUpscaling = "Upscale video.";
    };

    newTabs =
      setting.schemaOptions {
        newTabOpens = "What a new tab opens: the New Tab page (`page`) or the command bar (`commandBar`).";
        newTabPosition = "Where new tabs are added in the tab list.";
        newTabButtonPosition = null;
        showTabMenuButton = "Show the tab menu button.";
        appLinksFirst = "Put links opened from other apps at the top, just below the pinned tabs.";
        shareTabsAcrossWindows = "Show the same tabs in every window.";
      }
      // {
        newTabUrl = setting.unset types.str "URL of the page opened instead of the New Tab page.";
      };

    links = setting.schemaOptions {
      openLinksInLittleArdia = "Open links from other apps in Little Ardia, a small window of its own.";
      littleArdiaOpensNewTabLinks = "Load links that would open a new tab in place inside a Little Ardia window.";
      littleArdiaShortcutFromAnyApp = "Let the Little Ardia shortcut work while another app is in front.";
      peekLinksToOtherSites = "Open links to other sites from Top Apps and pinned tabs in Peek.";
      newTabLinksOpenIn = "Where links that would open a new tab are opened.";
      popupsOpenAsTabs = "Open pop-up windows from pages as tabs.";
      openLinksInApps = "Open links to a site installed as an app in that app.";
      peekButtons = "Where the Close, Open as Tab and Split View buttons of Peek are shown: in the title bar (`top`) or beside it.";
    };

    cleanUp = setting.schemaOptions {
      cleanUpInactiveTabsAfterMinutes = "Minutes after which unused tabs are closed.";
      suggestCleanUp = "Suggest a clean-up of tabs.";
      tidyTabs = "Group tabs by site once there are more than six.";
    };

    pictureInPictureCaptions = setting.schemaOptions {
      pipCaptionSize = "Text size of captions in Picture in Picture, in percent.";
      pipCaptionOpacity = "Background opacity of captions in Picture in Picture, in percent.";
      pipCaptionWeight = "Text weight of captions in Picture in Picture.";
      pipCaptionPosition = "Position of captions in Picture in Picture.";
      pipCaptionLines = "Maximum number of caption lines in Picture in Picture.";
    };
  };

  config.programs.ardia.intermediate = {
    config = setting.schemaValues [
      cfg.layout
      cfg.tabsAndTopApps
      cfg.newTabs
      cfg.links
      cfg.cleanUp
      cfg.pictureInPictureCaptions
    ];
    state.sessionSettings = {
      inherit (cfg.newTabs) newTabUrl;
    };
  };
}
