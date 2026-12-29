{
  dotfiles.modules = {
    darwin.fonts.koruri =
      { pkgs, ... }:
      {
        fonts.packages = [ pkgs.koruri ];
      };

    homeManager.fonts.koruri =
      { lib, pkgs, ... }:
      lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
        fonts.fontconfig.enable = true;
        home.packages = [ pkgs.koruri ];
      };
  };
}
