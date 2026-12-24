{
  flake.modules.homeManager.tinycast =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
      home.packages = [ pkgs.tinycast ];

      # 更新の確認を無効化
      targets.darwin.defaults."com.abueammar.tinycast".automaticallyCheckForUpdates = false;

      launchd.agents.tinycast = {
        enable = true;
        config = {
          Label = "com.abueammar.tinycast";
          ProgramArguments = [
            "${config.home.homeDirectory}/${config.targets.darwin.copyApps.directory}/Tinycast.app/Contents/MacOS/Tinycast"
          ];
          RunAtLoad = true;
          KeepAlive = false;
        };
      };
    };
}
