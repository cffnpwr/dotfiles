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
        description = "Identifier of the site search.";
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
    };
  };

  themeLookType = types.submodule {
    options = {
      colors = mkOption {
        type = types.addCheck (types.nonEmptyListOf (types.strMatching "#[0-9a-fA-F]{6}")) (
          colors: lib.length colors <= 3
        );
        example = [ "#2f334d" ];
        description = "One to three colors of the window background, blended into a gradient.";
      };
      intensity = mkOption {
        type = types.numbers.between 0 1;
        default = 0.6;
        description = "How strongly the colors cover the blurred content behind the window.";
      };
      translucency = mkOption {
        type = types.numbers.between 0 1;
        default = 1;
        description = "How much of the content behind the window shows through. `0` paints the colors opaquely.";
      };
    };
  };

  themeType = types.submodule {
    options = {
      light = mkOption {
        type = themeLookType;
        description = "Window background in the light appearance.";
      };
      dark = mkOption {
        type = themeLookType;
        description = "Window background in the dark appearance.";
      };
    };
  };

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
        description = "Window background used instead of the one derived from `color`. `null` leaves the current one unchanged.";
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
        apply = lib.unique;
        description = ''
          URLs of the pages placed in Top Apps.
          When they differ from the ones in Ardia, all Top Apps are recreated in this order.
        '';
      };
    };
  };

  extensionType = types.submodule {
    options.id = mkOption {
      type = types.strMatching "[a-p]{32}";
      description = "Extension ID in the Chrome Web Store.";
    };
  };

  setting = import ../schema.nix { inherit lib pkgs; };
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

    search.customSiteSearches = setting.unset (types.listOf searchEngineType) "Sites searched from the address bar by typing their keyword.";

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
      description = ''
        Extensions installed from the Chrome Web Store.
        Those not listed here are removed.
      '';
    };
  };

  config.programs.ardia.intermediate = {
    state.sessionSettings = {
      inherit (cfg.search) customSiteSearches;
    };
    state.profiles = cfg.entries;
    state.extensions = lib.mapAttrsToList (_: extension: extension.id) cfg.extensions;
    state.preferences = {
      autofill = {
        profile_enabled = cfg.passwordsAndAutofill.saveAndFillAddresses;
        credit_card_enabled = cfg.passwordsAndAutofill.saveAndFillCards;
      };
      credentials_enable_service = cfg.passwordsAndAutofill.saveAndFillPasswords;
    };
  };
}
