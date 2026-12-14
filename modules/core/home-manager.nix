{
  dotfiles.modules.common.homeManager = {
    home-manager = {
      useGlobalPkgs = true;
      useUserPackages = true;

      backupFileExtension = "backup-before-hm";
    };
  };

  flake.modules.homeManager.core =
    { lib, pkgs, ... }:
    {
      programs.home-manager.enable = true;

      fonts.fontconfig.enable = true;

      targets.darwin = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
        copyApps.enable = true;
        linkApps.enable = false;
      };
    };
}
