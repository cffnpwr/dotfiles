{
  config,
  ...
}:
let
  userConfig = config.dotfiles.users.cffnpwr;
in
{
  dotfiles.users.cffnpwr = {
    username = "cffnpwr";

    git = {
      username = "cffnpwr";
      email = "86540016+cffnpwr@users.noreply.github.com";
    };

    github.username = "cffnpwr";
  };

  dotfiles.modules.common.cffnpwr =
    { pkgs, ... }:
    {
      users.users.${userConfig.username} = {
        description = userConfig.username;
        name = userConfig.username;
        home =
          if pkgs.stdenv.hostPlatform.isDarwin then
            "/Users/${userConfig.username}"
          else
            "/home/${userConfig.username}";
      };
    };

  flake.modules = {
    darwin.cffnpwr = {
      system.primaryUser = userConfig.username;
    };

    nixos.cffnpwr = {
      users.users.${userConfig.username} = {
        isNormalUser = true;
        extraGroups = [ "wheel" ];
      };
    };
  };
}
