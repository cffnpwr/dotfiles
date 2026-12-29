{
  dotfiles.modules = {
    darwin.core.darwin-defaults =
      { config, lib, ... }:
      let
        inherit (config.users.users.${config.system.primaryUser}) home;

        # 値の変更時に再起動するプロセス
        restartTargets = [
          "Finder"
          "ControlCenter"
          "SystemUIServer"
        ];

        # targets.darwin.copyAppsによるアプリの配置先
        hmApps = "${home}/Applications/Home Manager Apps";

        defaults = {
          controlcenter.BatteryShowPercentage = true;

          # ウィンドウを最小化するメニュー項目のショートカットをcmd+Mからcmd+opt+ctrl+shift+Mに変更
          # 「アプリのショートカット」はメニュー項目の名前で対象を指定するため、日本語表示と英語表示の名前を列挙
          CustomUserPreferences.NSGlobalDomain.NSUserKeyEquivalents = {
            "しまう" = "@~^$m";
            Minimize = "@~^$m";
          };

          dock = {
            autohide = true;
            expose-group-apps = true;
            mineffect = "scale";
            orientation = "bottom";
            show-recents = false;

            # ホットコーナーの値1は無効
            wvous-bl-corner = 1;
            wvous-br-corner = 1;
            wvous-tl-corner = 1;
            wvous-tr-corner = 1;

            persistent-apps = [
              { app = "${hmApps}/Ardia.app"; }
              { app = "${hmApps}/Ghostty.app"; }
              { app = "/System/Applications/System Settings.app"; }
            ];
            persistent-others = [
              {
                folder = {
                  path = "${home}/Downloads";
                  arrangement = "date-modified";
                  showas = "grid";
                };
              }
            ];
          };

          finder = {
            _FXShowPosixPathInTitle = true;
            AppleShowAllExtensions = true;
            AppleShowAllFiles = true;
            CreateDesktop = false;
            FXEnableExtensionChangeWarning = false;
            ShowExternalHardDrivesOnDesktop = false;
            ShowPathbar = true;
            ShowStatusBar = true;
          };

          menuExtraClock.ShowSeconds = true;

          NSGlobalDomain = {
            AppleShowAllExtensions = true;
            AppleShowAllFiles = true;
            InitialKeyRepeat = 15;
            KeyRepeat = 2;
            "com.apple.keyboard.fnState" = true;
          };

          trackpad = {
            Clicking = true;
            # 2は上へのスワイプでMission Control・下へのスワイプでApp Exposé
            TrackpadThreeFingerVertSwipeGesture = 2;
          };
        };

        hashAlg = "sha256";
        hashFile = "/var/db/cffnpwr/dotfiles/defaults.${hashAlg}";
        evaluatedDefaults = config.system.defaults // {
          # 改名前のオプションの評価で出力されるtraceを防ぐため除外
          dock = removeAttrs config.system.defaults.dock [ "expose-group-by-app" ];
        };
        defaultsHash = builtins.hashString hashAlg (
          builtins.toJSON (builtins.intersectAttrs defaults evaluatedDefaults)
        );
      in
      {
        system = {
          inherit defaults;

          activationScripts.userDefaults.text = lib.mkAfter ''
            if [ "$(cat ${hashFile} 2>/dev/null)" != ${lib.escapeShellArg defaultsHash} ]; then
              echo >&2 "restarting ${lib.concatStringsSep " " restartTargets}..."
              ${lib.concatMapStringsSep "\n" (
                t: "killall -qu ${lib.escapeShellArg config.system.primaryUser} ${t} || true"
              ) restartTargets}
              mkdir -p ${dirOf hashFile}
              printf '%s' ${lib.escapeShellArg defaultsHash} > ${hashFile}
            fi
          '';
        };
      };

    # currentHostの設定はユーザー単位のため、home-managerで書き込む
    homeManager.core.darwin-defaults =
      { lib, pkgs, ... }:
      lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
        targets.darwin.currentHostDefaults."com.apple.Spotlight".MenuItemHidden = 1;
      };
  };
}
