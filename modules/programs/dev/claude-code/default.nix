{
  dotfiles.modules.homeManager.dev.claude-code =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      settingsPath = "${config.programs.claude-code.configDir}/settings.json";
      # Claude Codeが書き込んだ値をactivationの後も保持するトップレベルのキー
      # model: /modelが保存する既定のモデル
      # modelSettings: /effortが保存するモデルごとのeffort
      preservedSettingsKeys = [
        "model"
        "modelSettings"
      ];
    in
    {
      programs.claude-code = {
        enable = true;
        package = pkgs.llm-agents.claude-code;
        # /model・/effortがsettings.jsonへ保存するため、書き込み可能なファイルにする
        mutableSettings = true;
        settings = {
          "$schema" = "https://json.schemastore.org/claude-code-settings.json";
          agentPushNotifEnabled = true;
          alwaysThinkingEnabled = true;
          attribution = {
            commit = "";
            pr = "";
          };
          autoMemoryEnabled = false;
          # claude.aiのコネクタで不要なものを読み込まない
          # serverUrlの指定が1件でもあると組み込みのclaude-code-remoteが読み込まれない（原因不明）
          deniedMcpServers = [
            # Gmail
            { serverUrl = "https://gmailmcp.googleapis.com/mcp/v1"; }
            # Google Calendar
            { serverUrl = "https://calendarmcp.googleapis.com/mcp/v1"; }
            # Google Drive
            { serverUrl = "https://drivemcp.googleapis.com/mcp/v1"; }
          ];
          remoteControlAtStartup = false;
          spinnerTipsEnabled = false;
          switchModelsOnFlag = false;
          theme = "auto";
          tui = "fullscreen";
          useAutoModeDuringPlan = true;
          env = {
            CLAUDE_CODE_AUTO_CONNECT_IDE = "false";
            CLAUDE_CODE_DISABLE_FEEDBACK_SURVEY = "1";
            CLAUDE_CODE_ENABLE_PROMPT_SUGGESTION = "false";
            CLAUDE_CODE_IDE_SKIP_AUTO_INSTALL = "1";
            CLAUDE_CODE_IDE_SKIP_VALID_CHECK = "1";
            DISABLE_AUTOUPDATER = "1";
            DISABLE_ERROR_REPORTING = "1";
            DISABLE_FEEDBACK_COMMAND = "1";
          };
          permissions = {
            allow = [
              "Bash(gh api -X GET *)"
              "Bash(gh api --method GET *)"
              "Bash(gh api *)"
              "Bash(gh repo view *)"
              "Bash(gh search *)"
              "Bash(gh release list *)"
              "Bash(gh run list *)"
              "Bash(gh run view *)"
              "Bash(gh pr list *)"
              "Bash(gh pr status *)"
              "Bash(gh pr checks *)"
              "Bash(gh pr view *)"
              "Bash(gh issue list *)"
              "Bash(gh issue view *)"
              "Bash(gh auth status)"
              "Bash(gh status)"
              "Bash(git status)"
              "Bash(git log *)"
              "Bash(git diff *)"
              "Bash(git show *)"
              "Bash(git remote *)"
              "Bash(ls)"
              "Bash(ls *)"
              "Bash(cat *)"
              "Bash(find *)"
              "Bash(grep *)"
              "Bash(curl *)"
              "Bash(curl -I *)"
              "Bash(curl --head *)"
              "Bash(sheldon lock *)"
              "Bash(sheldon info *)"
              "Bash(mise outdated *)"
              "Bash(mise list-remote *)"
              "Bash(mise plugins *)"
              "Bash(mise settings *)"
              "Bash(mise tasks *)"
              "Bash(mise env *)"
              "Bash(mise --version)"
              "Bash(mise list)"
              "Bash(mise current)"
              "Bash(mise ls)"
              "Bash(mise doctor)"
              "Bash(mise which *)"
              "Bash(mkdir *)"
              "Bash(cd *)"
              "Bash(cargo *)"
              "Agent"
              "AskUserQuestion"
              "CronCreate"
              "CronDelete"
              "CronList"
              "EnterPlanMode"
              "EnterWorktree"
              "ExitWorktree"
              "Glob"
              "Grep"
              "ListMcpResourcesTool"
              "Read"
              "ReadMcpResourceTool"
              "TaskCreate"
              "TaskGet"
              "TaskList"
              "TaskOutput"
              "TaskStop"
              "TaskUpdate"
              "TodoWrite"
              "ToolSearch"
              "WebFetch"
              "WebSearch"
              "mcp__deepwiki__ask_question"
              "mcp__deepwiki__read_wiki_contents"
              "mcp__deepwiki__read_wiki_structure"
            ];
            ask = [
              "Bash(gh pr close *)"
              "Bash(gh issue close *)"
              "Bash(gh repo create *)"
              "Bash(gh release create *)"
              "Bash(gh api -X DELETE *)"
              "Bash(gh api --method DELETE *)"
              "Bash(curl -X DELETE *)"
              "Bash(curl --request DELETE *)"
              "Bash(cargo publish *)"
              "Bash(cargo login *)"
              "Bash(cargo logout)"
            ];
            defaultMode = "auto";
          };
          statusLine = {
            type = "command";
            command = "bash ${./statusline.sh}";
          };
          outputStyle = "japanese-prose";
        };
        context = ./CLAUDE.md;
        outputStyles.japanese-prose = ./output-styles/japanese-prose.md;
      };

      # preservedSettingsKeys以外のキーをsettings.jsonから削除する
      # 宣言した値は、この後にclaudeCodeSettingsがマージする
      home.activation.claudeCodePruneSettings =
        lib.hm.dag.entryBetween [ "claudeCodeSettings" ] [ "linkGeneration" ]
          ''
            settings_path=${lib.escapeShellArg settingsPath}
            if [[ -f "$settings_path" && ! -L "$settings_path" ]]; then
              if [[ -v DRY_RUN ]]; then
                echo "Would prune undeclared keys from $settings_path"
              else
                pruned_path="$(${lib.getExe' pkgs.coreutils "mktemp"} "$settings_path.pruned.XXXXXX")"
                ${lib.getExe pkgs.jq} --argjson keep ${lib.escapeShellArg (builtins.toJSON preservedSettingsKeys)} \
                  'with_entries(select(.key as $key | $keep | index($key) != null))' \
                  "$settings_path" > "$pruned_path"
                ${lib.getExe' pkgs.coreutils "chmod"} 600 "$pruned_path"
                ${lib.getExe' pkgs.coreutils "mv"} -f "$pruned_path" "$settings_path"
              fi
            fi
          '';

      home.file = {
        "${config.programs.claude-code.configDir}/keybindings.json".text = builtins.toJSON {
          "$docs" = "https://code.claude.com/docs/en/keybindings";
          "$schema" = "https://www.schemastore.org/claude-code-keybindings.json";
          bindings = [
            {
              bindings = {
                "cmd+enter" = "chat:submit";
                enter = "chat:newline";
              };
              context = "Chat";
            }
          ];
        };
      };
    };
}
