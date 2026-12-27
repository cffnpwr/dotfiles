{
  flake.modules.homeManager.notchnook-pro =
    { lib, pkgs, ... }:
    lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
      home.packages = [ pkgs.notchnook-pro ];
    };
}
