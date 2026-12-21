{
  flake.modules.nixos.niri = {
    programs.niri.enable = true;
  };

  flake.modules.homeManager.niri =
    { lib, pkgs, ... }:
    lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
      wayland.windowManager.niri = {
        enable = true;

        # systemdのユニットとXDGポータルはNixOSのprograms.niriが導入
        systemd.enable = false;
        portalPackage = null;

        enableDefaultConfig = true;

        settings.binds."Mod+T" = {
          _props.hotkey-overlay-title = "Open a Terminal: ghostty";
          spawn = [ "ghostty" ];
        };
      };
    };
}
