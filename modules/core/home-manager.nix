{
  dotfiles.modules = {
    common.core.homeManager = {
      home-manager = {
        useGlobalPkgs = true;
        useUserPackages = true;

        backupFileExtension = "backup-before-hm";
      };
    };

    homeManager.core.homeManager =
      { lib, pkgs, ... }:
      {
        programs.home-manager.enable = true;

        fonts.fontconfig.enable = true;

        targets.darwin = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
          copyApps.enable = true;
          linkApps.enable = false;
        };
      };
  };
}
