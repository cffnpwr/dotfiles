{
  dotfiles.modules.homeManager.container.podman =
    { lib, pkgs, ... }:
    {
      home.packages = lib.filter (lib.meta.availableOn pkgs.stdenv.hostPlatform) [ pkgs.podman ];
    };
}
