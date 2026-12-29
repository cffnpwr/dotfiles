{
  dotfiles.modules.nixos.hosts.cpwr-game = {
    services.xserver.videoDrivers = [ "nvidia" ];

    hardware.nvidia.open = true;
  };
}
