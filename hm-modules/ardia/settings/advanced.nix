{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib) mkOption types;

  setting = import ../schema.nix {
    inherit lib pkgs;
    inherit (config.programs.ardia) package;
  };

  cfg = config.programs.ardia.advanced;
  inherit (cfg.browsing) chromiumSettings;

  engineType = types.enum [
    "chromium"
    "webkit"
  ];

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
    browsing =
      setting.schemaOptions {
        showFullUrl = "Show the full URL in the address bar.";
        commandScrollZoom = "Zoom pages with ⌘-scroll.";
      }
      // {
        chromiumSettings = {
          doNotTrack = setting.unset types.bool "Send Do Not Track requests.";
          fonts = {
            standard = fontFamilyOption "the default font";
            serif = fontFamilyOption "`serif`";
            sansSerif = fontFamilyOption "`sans-serif`";
            fixed = fontFamilyOption "`monospace`";
          };
        };
      };

    performance = setting.schemaOptions {
      memorySaver = "Put idle tabs to sleep automatically.";
      memorySaverMode = null;
      loadProfilesWhenOpened = null;
      unloadProfilesAfter = null;
      keepActiveSites = "Sites that never go to sleep.";
      sleepUnusedTabsAfter = "Time after which unused tabs, including pinned tabs, are put to sleep. Takes effect while Memory Saver is on.";
      batterySaverWhen = "When Battery Saver pauses busy background tabs.";
      busyTabWarnings = "Warn when a hidden tab keeps the processor busy.";
    };

    webEngine = {
      pageEngine = setting.unset engineType "Engine that opens pages without a per-site engine when `engineMode` is `automatic`.";
      websiteEngines = setting.unset (types.attrsOf engineType) "Engine for each site, keyed by an origin such as `https://example.com`.";
      protectedVideoInWebKit = setting.unset types.bool "Open the video streaming sites defined by Ardia in WebKit.";
      offerWebKitForProtectedVideo = setting.unset types.bool "Offer opening the page in WebKit when Chromium cannot play protected video.";
    };

    switchingEngines = {
      engineSwitchKeepsPage = setting.unset types.bool "Keep showing the previous page while the engine is being switched.";
      engineSwitchAsksAboutUnsavedWork = setting.unset types.bool "Ask before an engine switch reloads a page that has unsaved input.";
      engineSwitchCarriesSiteData = setting.unset types.bool "Carry cookies over when the engine is switched.";
    };

    webKitPages.webKitFraudWarnings = setting.unset types.bool "Show fraudulent website warnings on WebKit pages.";

    commandLineAndAutomation =
      setting.schemaOptions {
        launchActions = null;
        omniboxProviders = null;
      }
      // {
        cliControl = setting.unset types.bool "Accept control from programs such as the `ardia` command.";
        showCliPill = setting.unset types.bool "Show the program controlling Ardia at the bottom of the page.";
        cliPrivateWindows = setting.unset types.bool "Let programs open private windows.";
      };
  };

  config.programs.ardia.intermediate = {
    config = setting.schemaValues [
      cfg.browsing
      cfg.performance
      cfg.commandLineAndAutomation
    ];
    state.sessionSettings = {
      inherit (cfg.webEngine)
        pageEngine
        websiteEngines
        protectedVideoInWebKit
        offerWebKitForProtectedVideo
        ;
      inherit (cfg.switchingEngines)
        engineSwitchKeepsPage
        engineSwitchAsksAboutUnsavedWork
        engineSwitchCarriesSiteData
        ;
      inherit (cfg.webKitPages) webKitFraudWarnings;
      inherit (cfg.commandLineAndAutomation) cliControl showCliPill cliPrivateWindows;
    };
    state.preferences = {
      enable_do_not_track = chromiumSettings.doNotTrack;
      webkit.webprefs.fonts = lib.filterAttrs (_: families: families != { }) {
        inherit (chromiumSettings.fonts) standard serif fixed;

        sansserif = chromiumSettings.fonts.sansSerif;
      };
    };
  };
}
