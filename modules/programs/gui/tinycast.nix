{
  dotfiles.modules.homeManager.gui.tinycast =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      bundleID = "com.abueammar.tinycast";
    in
    lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
      home.packages = [ pkgs.tinycast ];

      # 更新の確認を無効化
      targets.darwin.defaults.${bundleID}.automaticallyCheckForUpdates = false;

      launchd.agents.tinycast = {
        enable = true;
        config = {
          ProgramArguments = [
            "${config.home.homeDirectory}/${config.targets.darwin.copyApps.directory}/Tinycast.app/Contents/MacOS/Tinycast"
          ];
          RunAtLoad = true;
          KeepAlive = false;
        };
      };
    };
}
