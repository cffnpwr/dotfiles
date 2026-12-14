{ inputs, config, ... }:
let
  userCffnpwr = config.dotfiles.users.cffnpwr;
in
{
  flake.modules.darwin."hosts/cpwr-mba5" = {
    imports = [ inputs.home-manager.darwinModules.home-manager ];

    nixpkgs.hostPlatform = "aarch64-darwin";

    users = {
      knownUsers = [ userCffnpwr.username ];
      users.${userCffnpwr.username}.uid = 501;
    };

    home-manager.users.${userCffnpwr.username}.imports =
      builtins.attrValues config.flake.modules.homeManager;
  };
}
