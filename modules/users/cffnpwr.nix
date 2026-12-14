{
  config,
  ...
}:
{
  dotfiles.users.cffnpwr = {
    username = "cffnpwr";
    homedir = {
      darwin = "/Users/cffnpwr";
      linux = "/home/cffnpwr";
    };

    git = {
      username = "cffnpwr";
      email = "86540016+cffnpwr@users.noreply.github.com";
    };

    github.username = "cffnpwr";
  };

  dotfiles.modules.common.cffnpwr =
    { pkgs, ... }:
    let
      userConfig = config.dotfiles.users.cffnpwr;
    in
    {
      users.users.${userConfig.username} = {
        description = userConfig.username;
        name = userConfig.username;
        home =
          if pkgs.stdenv.hostPlatform.isDarwin then userConfig.homedir.darwin else userConfig.homedir.linux;
      };
    };

  flake.modules = {
    darwin.cffnpwr =
      { ... }:
      let
        userConfig = config.dotfiles.users.cffnpwr;
      in
      {
        system.primaryUser = userConfig.username;
      };
  };
}
