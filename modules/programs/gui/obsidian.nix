{
  dotfiles.modules.homeManager.gui.obsidian =
    { lib, pkgs, ... }:
    {
      home.packages = lib.filter (lib.meta.availableOn pkgs.stdenv.hostPlatform) [ pkgs.obsidian ];
    };
}
