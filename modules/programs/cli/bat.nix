{
  dotfiles.modules.homeManager.cli.bat =
    { lib, pkgs, ... }:
    {
      home.packages = lib.filter (lib.meta.availableOn pkgs.stdenv.hostPlatform) [ pkgs.bat ];
    };
}
