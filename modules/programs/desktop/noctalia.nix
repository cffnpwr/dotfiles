{ inputs, ... }:
{
  dotfiles.modules = {
    nixos.desktop.noctalia = {
      imports = [ inputs.noctalia.nixosModules.default ];

      programs.noctalia.enable = true;

      # Bluetooth・バッテリー・電源プロファイルの機能に必要なサービスを有効化
      # recommendedServicesはNetworkManagerも有効にするため、systemd-networkdの構成では使用しない
      hardware.bluetooth.enable = true;
      services = {
        upower.enable = true;
        power-profiles-daemon.enable = true;

        # クリップボードと通知の履歴を暗号化する鍵の保存先
        gnome.gnome-keyring.enable = true;
      };
    };

    homeManager.desktop.noctalia =
      { lib, pkgs, ... }:
      let
        inherit (lib.generators) mkLuaInline;

        msg = command: mkLuaInline ''hl.dsp.exec_cmd("noctalia msg ${command}")'';
        bind = key: command: {
          _args = [
            key
            (msg command)
          ];
        };
        bindVolume = key: command: {
          _args = [
            key
            (msg command)
            {
              locked = true;
              repeating = true;
            }
          ];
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

          wayland.windowManager.hyprland = {
            settings = {
              bind = [
                (bind "SUPER + Space" "panel-toggle launcher")
                (bind "SUPER + S" "panel-toggle control-center")
                (bind "SUPER + ALT + L" "session lock")

                (bindVolume "XF86AudioRaiseVolume" "volume-up")
                (bindVolume "XF86AudioLowerVolume" "volume-down")
                {
                  _args = [
                    "XF86AudioMute"
                    (msg "volume-mute")
                    { locked = true; }
                  ];
                }
              ];

              window_rule = [
                {
                  match.class = "dev.noctalia.Noctalia";
                  float = true;
                  size = "monitor_w*0.5625 monitor_h*0.85";
                }
              ];

              # Noctaliaのアニメーションとの重複を防ぐ
              layer_rule = {
                name = "noctalia-no-anim";
                match.namespace = "^noctalia-(bar-.+|notification|dock|panel|attached-panel|osd|window-switcher)$";
                no_anim = true;
              };
            };

            submaps.service.settings.bind = [
              (bindVolume "Up" "volume-up")
              (bindVolume "Down" "volume-down")
              {
                _args = [
                  "SHIFT + Down"
                  (mkLuaInline ''function() hl.dispatch(hl.dsp.submap("reset")) hl.dispatch(hl.dsp.exec_cmd("noctalia msg volume-set 0")) end'')
                ];
              }
            ];
          };
        };
      };
  };
}
