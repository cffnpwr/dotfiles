{
  dotfiles.modules.homeManager.cli.watch =
    { lib, pkgs, ... }:
    {
      home.packages = lib.filter (lib.meta.availableOn pkgs.stdenv.hostPlatform) [ pkgs.unixtools.watch ];
    };
}
