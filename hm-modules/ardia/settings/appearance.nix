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
  cfg = config.programs.ardia.appearance;
in
{
  options.programs.ardia.appearance = {
    look = setting.schemaOptions {
      appearance = "Theme of the interface: automatic, light or dark.";
      adaptiveDarkMode = "Adapt light websites to dark when Ardia is in dark mode. Sites with their own dark mode stay untouched.";
      interfaceStyle = "Style of the interface: glass or classic.";
      glassTintWithTheme = null;
      glassTintAmount = "Amount of the glass tint.";
      elementOutlines = "Draw outlines around tiles and fields.";
      extendWebsiteColor = "Extend the website color into the tab bar.";
      selectedTabGlow = "Glow around the selected tab.";
      selectedTopApp = "How the selected Top App is marked.";
      appIconTintWithTheme = "Tint the Default app icon with the profile color.";
    };

    windowButtons = setting.schemaOptions {
      windowButtons = null;
    };

    sizeAndText = setting.schemaOptions {
      interfaceScale = "Size of the Ardia interface. Web pages are not resized.";
      sidebarTextSize = "Text size of the sidebar.";
      sidebarTextContrast = null;
      defaultPageZoom = "Default page zoom. Sites zoomed individually keep their own zoom.";
    };

    switchingTabs = setting.schemaOptions {
      tabSwitcherOrder = "Order in which ⌃Tab goes through tabs: most recently used first (`recent`) or down the tab list (`inOrder`).";
      tabSwitcherView = "What the tab switcher shows: page previews (`thumbnails`), a compact list of titles and sites, or nothing.";
      afterClosingTab = "Tab that is selected after a tab is closed.";
      tabSwitcherProfiles = "Which tabs the tab switcher lists: the tabs of the current profile, or of every profile in the window.";
      slidingTabHighlight = "Slide the highlight of the selected tab when the selection changes.";
    };

    toolbar = setting.schemaOptions {
      addressBar = "Where the address bar is placed: in the toolbar above the page, or in the sidebar above the tabs.";
      commandBarPlacement = "Where ⌘L opens the command bar: at the address (`field`) or in the center of the window (`centred`). With `centredOnClick`, clicking the address opens it in the center too.";
      compactToolbar = null;
      addressBarButtons = "When the address bar buttons are shown. `hover` hides them until the pointer is over the address bar.";
      addressBarAction = "Action of the button at the end of the address bar.";
      minimalismMode = "Show only the tabs and the page, without the toolbar.";
      minimalismPinnedIcons = null;
      showBookmarks = null;
      bookmarksBar = "When the bookmarks bar is shown.";
    };

    pageFrame = setting.schemaOptions {
      pageFrame = "Width of the frame around the page, in points.";
      borderlessMode = null;
      pageFrameZeroInFullScreen = "Remove the frame around the page in full screen.";
      pageFrameZeroWhenTabsHidden = null;
      dragWindowFromAnySite = "Move the window by dragging a blank part of the toolbar of a site.";
      tabCornerRadius = "Corner radius of tabs, in points.";
    };
  };

  config.programs.ardia.intermediate = {
    config = setting.schemaValues [
      cfg.look
      cfg.windowButtons
      cfg.sizeAndText
      cfg.switchingTabs
      cfg.toolbar
      cfg.pageFrame
    ];
  };
}
