{
  dotfiles.modules = {
    nixos.gui.steam =
      { pkgs, ... }:
      {
        programs.steam = {
          enable = true;

          extraCompatPackages = [ pkgs.proton-ge-bin ];
        };
      };

    homeManager.gui.steam = {
      # Arknights: Endfieldのログイン用ウィンドウは、タイル配置されるとフルスクリーンのゲームウィンドウの背後に配置される
      wayland.windowManager.hyprland.settings.window_rule = [
        {
          match = {
            class = "^steam_app_4732690$";
            title = "^UIPlatform$";
          };
          float = true;
        }
      ];
    };
  };
}
