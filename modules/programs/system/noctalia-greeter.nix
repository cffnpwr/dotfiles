{ config, ... }:
let
  userCffnpwr = config.dotfiles.users.cffnpwr;
in
{
  dotfiles.modules.nixos.system.noctalia-greeter = {
    services.displayManager.noctalia-greeter = {
      enable = true;

      # 外観の同期だけを管理者の認証なしで許可
      passwordlessSyncUsers = [ userCffnpwr.username ];

      # Noctaliaのsystemdサービスが対応しているuwsm経由のセッションを既定で選択
      settings.session.default = "Hyprland (uwsm-managed)";
    };
  };
}
