{
  dotfiles.modules.homeManager.dev.omp =
    { pkgs, ... }:
    let
      yaml = pkgs.formats.yaml { };
    in
    {
      programs.omp = {
        enable = true;

        settings = {
          modelRoles.default = "kimi-code-global/k3.1-pro:high";
          symbolPreset = "nerd";
          composer = {
            shape = "pi";
            providerIcon = true;
          };
          theme = {
            dark = "dark-tokyo-night";
            light = "light-tokyo-night";
          };
          setupVersion = 3;
          tui = {
            screen = "fullscreen";
            textSizing = true;
          };
          terminal.showProgress = true;

          hideThinkingBlock = true;

          # 内蔵の1行statuslineは拡張の3行widgetへ置き換える
          statusLine = {
            preset = "custom";
            leftSegments = [ ];
            rightSegments = [ ];
          };
        };
      };

      home.file.".omp/agent/extensions/statusline.ts".source = ./statusline/statusline.ts;

      home.file.".omp/agent/keybindings.yml".source = yaml.generate "omp-keybindings.yml" {
        # Enterで改行、Cmd+Enterで送信
        "tui.input.submit" = "Super+Enter";
        "tui.input.newLine" = [
          "Enter"
          "Shift+Enter"
          "Ctrl+J"
        ];
      };
    };
}
