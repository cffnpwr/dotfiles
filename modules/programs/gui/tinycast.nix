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
