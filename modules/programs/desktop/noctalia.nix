{ inputs, ... }:
{
  flake.modules.nixos.noctalia = {
    imports = [ inputs.noctalia.nixosModules.default ];

    programs.noctalia.enable = true;

    # Bluetooth・バッテリー・電源プロファイルの機能に必要なサービスを有効化
    # recommendedServicesはNetworkManagerも有効にするため、systemd-networkdの構成では使用しない
    hardware.bluetooth.enable = true;
    services = {
      upower.enable = true;
      power-profiles-daemon.enable = true;
    };
  };

  flake.modules.homeManager.noctalia =
    { lib, pkgs, ... }:
    let
      whenLocked = command: {
        _props.allow-when-locked = true;
        spawn-sh = command;
      };
    in
    {
      imports = [ inputs.noctalia.homeModules.default ];

      config = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
        programs.noctalia = {
          enable = true;
          systemd.enable = true;

          # サービスの再起動時にNoctaliaから起動したアプリケーションが終了しないようにする
          settings.shell.launch_apps_as_systemd_services = true;
        };

        wayland.windowManager.niri.settings = {
          binds = {
            "Mod+D" = {
              _props.hotkey-overlay-title = "Run an Application: Noctalia";
              spawn-sh = "noctalia msg panel-toggle launcher";
            };
            "Mod+S".spawn-sh = "noctalia msg panel-toggle control-center";
            "Super+Alt+L" = {
              _props.hotkey-overlay-title = "Lock the Screen: Noctalia";
              spawn-sh = "noctalia msg session lock";
            };

            XF86AudioRaiseVolume = whenLocked "noctalia msg volume-up";
            XF86AudioLowerVolume = whenLocked "noctalia msg volume-down";
            XF86AudioMute = whenLocked "noctalia msg volume-mute";
          };

          # Noctaliaの通知のアクションとウィンドウのアクティブ化に必要
          debug.honor-xdg-activation-with-invalid-serial = { };

          _children = [
            {
              window-rule._children = [
                { match._props.app-id = "dev.noctalia.Noctalia"; }
                { open-floating = true; }
                { default-column-width.fixed = 1080; }
                { default-window-height.fixed = 920; }
              ];
            }
          ];
        };
      };
    };
}
