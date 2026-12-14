{
  dotfiles.modules.common.networking =
    { hostName, ... }:
    {
      networking.hostName = hostName;
    };

  flake.modules.darwin.networking =
    { hostName, ... }:
    {
      networking.computerName = hostName;
    };
}
