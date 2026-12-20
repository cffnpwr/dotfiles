{
  flake.modules.homeManager.ardia =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      lsregister = "/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister";
      ardiaAppPath = "${config.home.homeDirectory}/${config.targets.darwin.copyApps.directory}/Ardia.app";
    in
    {
      # TODO: hm-modulesが3つ以上になったらファイルごとのimportをやめて共通化
      imports = [ ../../../hm-modules/ardia ];

      programs.ardia = {
        enable = true;
        cli.enable = true;

        quitOnActivation = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin true;

        profiles = {
          entries.default = {
            name = "Personal";
            color = "neutral";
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

          search.searchSuggestions = true;

          passwordsAndAutofill = {
            saveAndFillPasswords = false;
            saveAndFillCards = false;
          };

          extensions = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
            keyguard.id = "pbgoonibllaljhcpadklliddccmhdehh";
            web-clipper-obsidian.id = "cnjifjpddelmedmihgijeibhnjfabmlf";
            tabwrangler.id = "egnjhciaieeiiohknchakcodbpgjnchh";
            hide-google-ai-overviews.id = "neibhohkbmfjninidnaoacabkjonbahn";
            claude.id = "fcoeoabgfenejglbffodgkkbkcdhcgfn";
          };
        };

        tabs = {
          layout.autoHideTabs = true;
          tabsAndTopApps.pinnedTabsReopenAtPinnedUrl = true;
        };

        appearance.toolbar.addressBar = "sidebar";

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

      home.activation.ardiaDefaultBrowser = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin (
        lib.hm.dag.entryAfter [ "copyApps" ] ''
          # defaultbrowserはLaunchServicesに登録されたアプリだけを選択できるため、ArdiaをLaunchServicesに登録
          run ${lsregister} -f ${lib.escapeShellArg ardiaAppPath}
          # defaultbrowserはバンドルID（com.ardia.browser）の末尾の要素（browser）をアプリの名前として扱う
          run ${pkgs.defaultbrowser}/bin/defaultbrowser browser
        ''
      );
    };
}
