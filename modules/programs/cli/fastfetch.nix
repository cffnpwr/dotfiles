{
  dotfiles.modules.homeManager.cli.fastfetch =
    { lib, pkgs, ... }:
    {
      home.packages = lib.filter (lib.meta.availableOn pkgs.stdenv.hostPlatform) [ pkgs.fastfetch ];
    };
}
