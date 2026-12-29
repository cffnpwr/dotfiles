{
  dotfiles.modules = {
    # nixpkgsのnetbird-uiはmacOSでbrokenのwebkitgtkに依存するためhomebrewから導入
    darwin.gui.netbird-ui = {
      homebrew = {
        taps = [
          {
            name = "netbirdio/tap";
            trusted = true;
          }
        ];
        casks = [ "netbirdio/tap/netbird-ui" ];
      };
    };

    homeManager.gui.netbird-ui =
      { lib, pkgs, ... }:
      {
        home.packages = lib.optionals pkgs.stdenv.hostPlatform.isLinux [ pkgs.netbird-ui ];

        launchd.agents.netbird-ui = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
          enable = true;
          config = {
            Label = "io.netbird.client";
            ProgramArguments = [ "/Applications/Netbird UI.app/netbird-ui" ];
            RunAtLoad = true;
            KeepAlive = false;
          };
        };
      };
  };
}
