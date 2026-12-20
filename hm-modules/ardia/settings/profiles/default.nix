{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib) mkOption types;

  searchUrlType = types.strMatching "https?://.*%s.*";

  searchEngineType = types.submodule {
    options = {
      id = mkOption {
        type = types.str;
        description = "Identifier referenced from `searchEngine`.";
      };
      name = mkOption { type = types.str; };
      keyword = mkOption {
        type = types.strMatching "[^[:space:][:upper:]]+";
        description = "Keyword that selects this search engine in the address bar.";
      };
      url = mkOption {
        type = searchUrlType;
        description = "Search URL in which `%s` stands for the search terms.";
      };
      brandColor = mkOption {
        # Ardiaは色を大文字の#RRGGBBで保存
        type = types.nullOr (types.strMatching "#[0-9A-F]{6}");
        default = null;
        description = "Color of the search engine in the address bar, as `#RRGGBB` in upper case.";
      };
    };
  };

  themeType = import ./theme.nix { inherit lib; };

  profileType = types.submodule {
    options = {
      name = mkOption { type = types.str; };
      color = mkOption {
        type = types.enum [
          "plum"
          "blue"
          "purple"
          "pink"
          "red"
          "orange"
          "yellow"
          "green"
          "neutral"
        ];
      };
      theme = mkOption {
        type = types.nullOr themeType;
        default = null;
        description = ''
          Theme that replaces the look of `color`.
          `null` keeps the look chosen in Ardia.
        '';
      };
      icon = mkOption {
        type = types.nullOr types.str;
        default = null;
        example = "symbol:briefcase";
        description = "`symbol:<SF Symbols name>` or an emoji. `null` shows the first character of the name.";
      };
      topApps = mkOption {
        type = types.listOf types.str;
        default = [ ];
        description = "URLs of the pages placed in Top Apps.";
      };
      pinnedTabs = mkOption {
        type = types.listOf types.str;
        default = [ ];
        description = "URLs of the pages kept as pinned tabs.";
      };
    };
  };

  extensionType = types.submodule {
    options = {
      id = mkOption {
        type = types.strMatching "[a-p]{32}";
        description = "Extension ID in the Chrome Web Store.";
      };
      enable = mkOption {
        type = types.bool;
        default = true;
        description = "Enable the extension after it is installed.";
      };
    };
  };

  setting = import ../../schema.nix {
    inherit lib pkgs;
    inherit (config.programs.ardia) package;
  };
  cfg = config.programs.ardia.profiles;
in
{
  options.programs.ardia.profiles = {
    entries = mkOption {
      type = types.attrsOf profileType;
      default = { };
      example = {
        default = {
          name = "Personal";
          color = "plum";
          topApps = [ "https://github.com/" ];
        };
      };
      description = "Profiles keyed by identifier. The identifier of the built-in profile is `default`.";
    };

    siteSettings = setting.schemaOptions {
      blockAutoplayEverywhere = "Block autoplay on every site except the sites allowed in Site Controls. Applies to Chromium tabs only.";
      blockNotificationRequests = "Block requests from sites to send notifications. Sites that are already allowed keep sending them.";
    };

    search =
      setting.schemaOptions {
        searchEngine = null;
        searchSuggestions = "Suggest searches while typing.";
        commandBarHistory = "Suggest pages from the history while typing.";
        showSelectionSearch = "Show a search button on selected text.";
      }
      // {
        customSearchEngines = mkOption {
          type = types.nullOr (types.listOf searchEngineType);
          default = null;
        };
        customSiteSearches = setting.unset (types.listOf searchEngineType) "Sites searched from the address bar by typing their keyword.";
        customSearchUrl = setting.unset searchUrlType "Search URL in which `%s` stands for the search terms. It is added as the search engine with the identifier `custom`.";
      };

    passwordsAndAutofill = {
      saveAndFillPasswords = setting.unset types.bool "Offer to save passwords and fill them in.";
      saveAndFillAddresses = setting.unset types.bool "Save addresses and fill them in.";
      saveAndFillCards = setting.unset types.bool "Save payment cards and fill them in.";
    };

    extensions = mkOption {
      type = types.attrsOf extensionType;
      default = { };
      example = {
        simple-translate.id = "ibplnjkanclpjokhdolnendpplpjiace";
      };
      description = "Extensions installed from the Chrome Web Store.";
    };

    allProfiles =
      setting.schemaOptions {
        showProfileDots = "Show the profile switcher in the sidebar.";
        mouseButtonsSwitchProfiles = "Switch profiles with the back and forward buttons of the mouse while the pointer is over the sidebar.";
        spacesFollowAppearance = "Make the colors of every profile follow the theme.";
      }
      // {
        defaultProfileId = setting.unset types.str "Identifier of the profile used by new windows.";
      };
  };

  config.programs.ardia.intermediate = {
    config = setting.schemaValues [
      cfg.siteSettings
      cfg.search
      cfg.allProfiles
    ];
    state.sessionSettings = {
      inherit (cfg.search) customSearchEngines customSiteSearches customSearchUrl;
      inherit (cfg.allProfiles) defaultProfileId;
    };
    state.profiles = lib.mapAttrs (
      _: profile:
      profile
      // {
        theme = lib.mapNullable (theme: {
          inherit (theme) mode dark;

          light = removeAttrs theme [
            "mode"
            "dark"
          ];
        }) profile.theme;
      }
    ) cfg.entries;
    state.extensions = lib.mapAttrsToList (_: extension: {
      inherit (extension) id;

      isEnabled = extension.enable;
    }) cfg.extensions;
    state.preferences = {
      autofill = {
        profile_enabled = cfg.passwordsAndAutofill.saveAndFillAddresses;
        credit_card_enabled = cfg.passwordsAndAutofill.saveAndFillCards;
      };
      credentials_enable_service = cfg.passwordsAndAutofill.saveAndFillPasswords;
    };
  };
}
