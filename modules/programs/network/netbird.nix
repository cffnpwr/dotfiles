{
  dotfiles.modules = {
    # netbird-uiが依存するためmacOSではnetbird-uiと同じtapから導入
    darwin.network.netbird = {
      homebrew = {
        taps = [
          {
            name = "netbirdio/tap";
            trusted = true;
          }
        ];
        brews = [ "netbirdio/tap/netbird" ];
      };
    };

    homeManager.network.netbird =
      { lib, pkgs, ... }:
      {
        home.packages = lib.optionals pkgs.stdenv.hostPlatform.isLinux [ pkgs.netbird ];
      };
  };
}
