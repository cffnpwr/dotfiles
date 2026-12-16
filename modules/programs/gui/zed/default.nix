{
  flake.modules.homeManager.zed =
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
