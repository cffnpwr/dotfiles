{
  dotfiles.modules.homeManager.gui.spotifast =
    { lib, pkgs, ... }:
    {
      home.packages = lib.filter (lib.meta.availableOn pkgs.stdenv.hostPlatform) [ pkgs.spotifast ];
    };
}
