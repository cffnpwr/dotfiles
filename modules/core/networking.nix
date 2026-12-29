{
  dotfiles.modules = {
    common.core.networking =
      { hostName, ... }:
      {
        networking.hostName = hostName;
      };

    nixos.core.systemd-networkd.networking.useNetworkd = true;

    darwin.core.networking =
      { hostName, ... }:
      {
        networking.computerName = hostName;
      };
  };
}
