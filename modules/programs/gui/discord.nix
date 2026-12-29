{
  dotfiles.modules.homeManager.gui.discord =
    { lib, pkgs, ... }:
    {
      home.packages = lib.filter (lib.meta.availableOn pkgs.stdenv.hostPlatform) [ pkgs.discord ];
    };
}
