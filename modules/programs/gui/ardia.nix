{
  dotfiles.modules.homeManager.gui.ardia =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      # TODO: hm-modulesが3つ以上になったらファイルごとのimportをやめて共通化
      imports = [ ../../../hm-modules/ardia ];

      programs.ardia = {
        enable = true;
        cli.enable = true;

        quitOnActivation = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin true;

        general.startupAndQuitting.warnBeforeQuitting = true;

        profiles = {
          entries.default = {
            name = "Personal";
            color = "neutral";
            theme = {
              light = {
                colors = [ "#dcdcdc" ];
                intensity = 0;
              };
              dark = {
                colors = [ "#323233" ];
                translucency = 0;
              };
            };
            icon = "symbol:cup.and.saucer.fill";
            topApps = [
              "https://submarin.online/"
              "https://www.youtube.com/"
              "https://mail.google.com/mail/u/0/#inbox"
              "https://github.com/"
              "https://calendar.google.com/calendar/u/0/r?pli=1"
              "https://messages.google.com/web/conversations"
            ];
          };

          search.customSiteSearches = [
            {
              id = "site-mxxcjs2c-1";
              name = "Google Translate";
              keyword = "tr";
              url = "https://translate.google.co.jp/?hl=ja&sl=auto&tl=ja&text=%s&op=translate";
            }
          ];

          passwordsAndAutofill = {
            saveAndFillPasswords = false;
            saveAndFillAddresses = false;
            saveAndFillCards = false;
          };

          extensions = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
            keyguard.id = "pbgoonibllaljhcpadklliddccmhdehh";
            web-clipper-obsidian.id = "cnjifjpddelmedmihgijeibhnjfabmlf";
            tabwrangler.id = "egnjhciaieeiiohknchakcodbpgjnchh";
            hide-google-ai-overviews.id = "neibhohkbmfjninidnaoacabkjonbahn";
            claude.id = "fcoeoabgfenejglbffodgkkbkcdhcgfn";
            vimium.id = "dbepggeogbaibhgnhhndojpepiihcmeb";
          };
        };

        tabs = {
          layout.autoHideTabs = true;
          tabsAndTopApps = {
            balancedTopApps = true;
            autoPictureInPicture = false;
          };
          newTabs = {
            newTabOpens = "commandBar";
            newTabPosition = "top";
            newTabButtonPosition = "top";
          };
        };

        appearance = {
          theme = "tokyonight-moon";
          themes.tokyonight-moon.dark = {
            accent = "#82aaff";
            card = "#24242580";
            chipText = "#c8d3f599";
            commandBarSelected = "#555558";
            formAccent = "#82aaff";
            formAccentPressed = "#589ed7";
            icon = "#c8d3f5c6";
            iconDisabled = "#c8d3f54d";
            mark = "#c8d3f5";
            ntpBarSolid = "#323233";
            onAccent = "#1b1d2b";
            panel = "#323233";
            placeholder = "#c8d3f587";
            popoverFill = "#323233f0";
            popoverTint = "#323233b8";
            ringRadioOn = "#c8d3f5";
            tabSelectedText = "#c8d3f5";
            textPrimary = "#c8d3f5";
            textSecondary = "#c8d3f599";
            textTab = "#c8d3f5c7";
            textTertiary = "#c8d3f566";
            toastFill = "#323233e6";
            tooltipFill = "#323233";
            tooltipText = "#c8d3f5";
          };
          look = {
            adaptiveDarkMode = true;
            adaptTextToColor = false;
            extendWebsiteColor = false;
          };
          switchingTabs.tabSwitcherOrder = "inOrder";
          toolbar = {
            addressBar = "sidebar";
            commandBarPlacement = "centred";
          };
        };

        shortcuts = {
          # cmd+Mでのウィンドウの最小化を無効化
          keyboard.shortcuts."std:performMiniaturize:" = "";
          clicks.peekModifier = "alt";
        };

        advanced.browsing.chromiumSettings = {
          doNotTrack = true;
          fonts = {
            sansSerif.Jpan = "Koruri";
            fixed.Jpan = "0xProto Nerd Font Mono";
          };
        };
      };

      # Ardiaが自身を更新すると、次回の適用でNixのバージョンへ戻り、新しいChromiumが使用したプロファイルを開けなくなるため自動更新を無効化
      targets.darwin.defaults."com.ardia.browser" = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
        SUEnableAutomaticChecks = false;
        SUAutomaticallyUpdate = false;
      };

      home.activation.ardiaDefaultBrowser =
        let
          lsregister = "/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister";
          ardiaAppPath = "${config.home.homeDirectory}/${config.targets.darwin.copyApps.directory}/Ardia.app";
        in
        lib.mkIf pkgs.stdenv.hostPlatform.isDarwin (
          lib.hm.dag.entryAfter [ "copyApps" ] ''
            # defaultbrowserはLaunchServicesに登録されたアプリだけを選択できるため、ArdiaをLaunchServicesに登録
            run ${lsregister} -f ${lib.escapeShellArg ardiaAppPath}
            # defaultbrowserはバンドルID（com.ardia.browser）の末尾の要素（browser）をアプリの名前として扱う
            run ${pkgs.defaultbrowser}/bin/defaultbrowser browser
          ''
        );
    };
}
