{
  dotfiles.modules.homeManager.network.wget =
    { lib, pkgs, ... }:
    {
      home.packages = lib.filter (lib.meta.availableOn pkgs.stdenv.hostPlatform) [ pkgs.wget ];
    };
}
