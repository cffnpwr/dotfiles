{
  dotfiles.modules.homeManager.dev.omp =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      yaml = pkgs.formats.yaml { };
      mcpJson = (pkgs.formats.json { }).generate "omp-mcp.json" {
        mcpServers = lib.mapAttrs (
          name: server:
          lib.hm.mcp.transformMcpServer {
            inherit server;
            extraTransforms = [
              lib.hm.mcp.addType
              (lib.hm.mcp.wrapEnvFilesCommand { inherit pkgs name; })
            ];
            exclude = [ "serverUrl" ];
          }
        ) config.programs.mcp.servers;
      };
    in
    {
      options.programs.omp.enableMcpIntegration = lib.mkOption {
        type = lib.types.bool;
        default = config.programs.mcp.enable;
        defaultText = lib.literalExpression "config.programs.mcp.enable";
        description = "Expose programs.mcp.servers to OMP via ~/.omp/agent/mcp.json.";
      };

      config = {
        programs = {
          mcp.enable = true;
          omp = {
            enable = true;

            settings = {
              modelRoles = {
                default = "kimi-code-global/k3.2-flash:high";
                plan = "kimi-code-global/k3.2-flash:high";
                smol = "opencode-go/deepseek-v4.1-flash:medium";
                impl = "opencode-go/deepseek-v4.1-flash:high";
                judge = "opencode-go/jev-1.16";
                slow = "kimi-code-global/k3.1-pro:high";
              };

              retry = {
                modelFallback = true;
                fallbackOn = "usage-limit";
                rateLimitWalksChain = true;
                fallbackChains = {
                  "kimi-code-global/k3.2-flash" = [
                    "opencode-go/kimi-k3.2-flash:high"
                  ];
                  "kimi-code-global/k3.1-pro" = [
                    "opencode-go/kimi-k3.1-pro:high"
                  ];
                  judge = [
                    "opencode-go/jev-1.14"
                    "opencode-go/jev-1.13-free"
                  ];
                };
              };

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
        };

        home = {
          activation.ompMcpJson =
            lib.mkIf (config.programs.omp.enable && config.programs.omp.enableMcpIntegration)
              {
                after = [ "writeBoundary" ];
                before = [ ];
                data = ''
                  run mkdir -p "$HOME/.omp/agent"
                  run install -m 600 ${mcpJson} "$HOME/.omp/agent/mcp.json"
                '';
              };

          file = {
            ".omp/agent/APPEND_SYSTEM.md".source = ./APPEND_SYSTEM.md;
            ".omp/agent/agents/impl.md".source = ./agents/impl.md;
            ".omp/agent/extensions/statusline.ts".source = ./statusline/statusline.ts;
            ".omp/agent/keybindings.yml".source = yaml.generate "omp-keybindings.yml" {
              # Enterで改行、Cmd+Enterで送信
              "tui.input.submit" = "Super+Enter";
              "tui.input.newLine" = [
                "Enter"
                "Shift+Enter"
                "Ctrl+J"
              ];
            };
          };
        };
      };
    };
}
