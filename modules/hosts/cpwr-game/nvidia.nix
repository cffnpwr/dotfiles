{
  dotfiles.modules.nixos.hosts.cpwr-game =
    { config, ... }:
    let
      nvidiaPackage = config.boot.kernelPackages.nvidiaPackages.stable;
    in
    {
      services.xserver.videoDrivers = [ "nvidia" ];

      hardware.nvidia = {
        open = true;

        # バッテリーを取り外した状態ではGPUの電力上限が80Wから30Wに下がるため、
        # ECが送る電力制限の通知（0xD2〜0xD5）を制限の無い通知（0xD1）として処理する
        package = nvidiaPackage // {
          open = nvidiaPackage.open.overrideAttrs (old: {
            patches = (old.patches or [ ]) ++ [ ./nvidia-ignore-power-limit-notification.patch ];
          });
        };
      };
    };
}
