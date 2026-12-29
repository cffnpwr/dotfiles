{ inputs, config, ... }:
let
  userCffnpwr = config.dotfiles.users.cffnpwr;
in
{
  dotfiles.modules.darwin.hosts.cpwr-mba5 =
    let
      darwinModules = config.dotfiles.modules.darwin;
      hmModules = config.dotfiles.modules.homeManager;
    in
    {
      nixpkgs.hostPlatform = "aarch64-darwin";

      users = {
        knownUsers = [ userCffnpwr.username ];
        users.${userCffnpwr.username}.uid = 501;
      };

      imports = [
        inputs.home-manager.darwinModules.home-manager

        darwinModules.users.cffnpwr

        darwinModules.core
        darwinModules.cli
        darwinModules.fonts
        darwinModules.gui
        darwinModules.network
        darwinModules.shell
        darwinModules.system

        {
          home-manager.users.${userCffnpwr.username}.imports = [
            hmModules.core

            hmModules.cli
            hmModules.container
            hmModules.desktop
            hmModules.dev
            hmModules.fonts
            hmModules.gui
            hmModules.network
            hmModules.security
            hmModules.shell
          ];
        }
      ];

    };
}
