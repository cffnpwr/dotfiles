{
  dotfiles.modules.homeManager.gui.notchnook-pro =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      bundleID = "com.getnotchnook.NotchNookPro";
    in
    lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
      home.packages = [ pkgs.notchnook-pro ];

      # 更新の確認を無効化
      targets.darwin.defaults.${bundleID}.SUEnableAutomaticChecks = false;

      launchd.agents.notchnook-pro = {
        enable = true;
        config = {
          ProgramArguments = [
            "${config.home.homeDirectory}/${config.targets.darwin.copyApps.directory}/NotchNook Pro.app/Contents/MacOS/NotchNook"
          ];
          RunAtLoad = true;
          KeepAlive = false;
        };
      };
    };
}
