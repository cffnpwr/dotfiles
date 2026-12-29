{
  dotfiles.modules.homeManager.cli.fd =
    { lib, pkgs, ... }:
    {
      home.packages = lib.filter (lib.meta.availableOn pkgs.stdenv.hostPlatform) [ pkgs.fd ];
    };
}
