{
  dotfiles.modules.homeManager.cli.herdr =
    { lib, pkgs, ... }:
    let
      serviceName = "dev.herdr";
    in
    {
      programs.herdr = {
        enable = true;
        settings = {
          onboarding = false;
          theme = {
            auto_switch = true;
            dark_name = "tokyo-night";
            light_name = "catppuccin-latte";
            # Tokyo Night Moonの配色定義
            custom.dark = {
              accent = "#82aaff";
              active_row_bg = "#2f334d";
              blue = "#82aaff";
              green = "#c3e88d";
              mauve = "#c099ff";
              overlay0 = "#636da6";
              overlay1 = "#737aa2";
              panel_bg = "#222436";
              peach = "#ff966c";
              red = "#ff757f";
              selection_bg = "#2d3f76";
              subtext0 = "#828bb8";
              surface0 = "#2f334d";
              surface1 = "#444a73";
              surface_dim = "#222436";
              teal = "#86e1fc";
              text = "#c8d3f5";
              yellow = "#ffc777";
            };
          };
          terminal = { };
          update = { };
          keys = {
            prefix = "ctrl+h";
          };
          ui = {
            agent_panel_sort = "priority";
            toast = {
              delivery = "terminal";
              herdr = { };
              clipboard = { };
            };
            sound.enabled = false;
          };
          session = { };
          remote = { };
          experimental = {
            pane_history = false;
          };
          advanced = { };
        };
      };

      home.file.".local/bin/herdr-attach" = {
        source = pkgs.replaceVars ./herdr-attach {
          inherit serviceName;
          herdr = lib.getExe pkgs.herdr;
        };
        executable = true;
      };

      launchd.agents.herdr = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
        enable = true;
        config = {
          Label = serviceName;
          ProgramArguments = [
            (lib.getExe pkgs.herdr)
            "server"
          ];
          RunAtLoad = true;
          KeepAlive = true;
        };
      };

      systemd.user.services.${serviceName} = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
        Unit.Description = "herdr server";
        Service = {
          ExecStart = "${lib.getExe pkgs.zsh} -l -c 'exec ${lib.getExe pkgs.herdr} server'";
          Restart = "always";
        };
        Install.WantedBy = [ "default.target" ];
      };
    };
}
