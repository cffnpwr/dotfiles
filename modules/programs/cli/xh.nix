{
  dotfiles.modules.homeManager.cli.xh =
    { lib, pkgs, ... }:
    {
      home.packages = lib.filter (lib.meta.availableOn pkgs.stdenv.hostPlatform) [ pkgs.xh ];
    };
}
