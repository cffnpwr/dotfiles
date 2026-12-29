{
  dotfiles.modules.homeManager.cli.jq =
    { lib, pkgs, ... }:
    {
      home.packages = lib.filter (lib.meta.availableOn pkgs.stdenv.hostPlatform) [ pkgs.jq ];
    };
}
