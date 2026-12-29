{
  dotfiles.modules.homeManager.gui.zed =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      programs.zed-editor = {
        enable = true;
        userSettings = import ./_settings.nix { inherit config lib pkgs; };
        userKeymaps = [
          {
            bindings = {
              # cmd+Mでのウィンドウの最小化を無効化
              cmd-m = null;
            };
          }
          {
            bindings = {
              cmd-enter = [
                "terminal::SendText"
                (builtins.fromJSON ''"\u001b[13;9u"'')
              ];
            };
            context = "Terminal";
          }
        ];
      };
    };
}
