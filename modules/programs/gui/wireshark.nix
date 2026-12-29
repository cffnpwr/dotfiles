{
  dotfiles.modules.homeManager.gui.wireshark =
    { lib, pkgs, ... }:
    {
      home.packages = lib.filter (lib.meta.availableOn pkgs.stdenv.hostPlatform) [ pkgs.wireshark ];
    };
}
