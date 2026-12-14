{
  dotfiles.modules.common.networking =
    { hostName, ... }:
    {
      networking.hostName = hostName;
    };

  flake.modules.nixos.systemd-networkd.networking.useNetworkd = true;

  flake.modules.darwin.networking =
    { hostName, ... }:
    {
      networking.computerName = hostName;
    };
}
