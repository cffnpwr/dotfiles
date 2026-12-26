{
  config,
  lib,
  pkgs,
  ...
}:
{
  agent = {
    dock = "right";
  };
  auto_install_extensions = {
    catppuccin = true;
    markdownlint = true;
    tokyo-night = true;
    vscode-icons = true;
  };
  auto_update = false;
  buffer_font_fallbacks = [
    "Koruri"
  ];
  buffer_font_family = "0xProto Nerd Font Mono";
  buffer_font_features = {
    calt = true;
    liga = true;
  };
  buffer_font_size = 13;
  collaboration_panel = {
    dock = "left";
  };
  cursor_blink = true;
  diagnostics = {
    include_warnings = true;
    inline = {
      enabled = true;
    };
  };
  edit_predictions = {
    provider = "copilot";
  };
  ensure_final_newline_on_save = true;
  format_on_save = "on";
  git = {
    git_gutter = "tracked_files";
    inline_blame = {
      enabled = true;
    };
    worktree_directory = "../.worktrees";
  };
  git_panel = {
    dock = "left";
  };
  icon_theme = {
    dark = "VSCode Icons for Zed (Dark)";
    light = "VSCode Icons for Zed (Light)";
    mode = "dark";
  };
  indent_guides = {
    active_line_width = 2;
    background_coloring = "indent_aware";
    coloring = "indent_aware";
    enabled = true;
    line_width = 1;
  };
  languages = {
    JavaScript = {
      code_actions_on_format = {
        "source.fixAll.eslint" = true;
      };
      formatter = [ ];
    };
    Markdown = {
      format_on_save = "off";
      formatter = "none";
    };
    TSX = {
      code_actions_on_format = {
        "source.fixAll.eslint" = true;
      };
      formatter = [ ];
    };
    TypeScript = {
      code_actions_on_format = {
        "source.fixAll.eslint" = true;
      };
      formatter = [ ];
    };
    Terraform = {
      language_servers = [
        "terraform-ls"
      ];
      formatter = "language_server";
    };
    "Terraform Vars" = {
      language_servers = [
        "terraform-ls"
      ];
      formatter = "language_server";
    };
  };
  lsp = {
    nixd = {
      # Dockから起動したZedはログインシェルのPATHでnixdを探すためパスを指定
      binary.path = lib.getExe pkgs.nixd;
      # nixfmtのパスを指定
      settings.formatting.command = [ (lib.getExe pkgs.nixfmt) ];
    };
    markdownlint = {
      settings = {
        MD013 = {
          code_blocks = false;
          heading_line_length = 120;
          line_length = 120;
          tables = false;
        };
        MD024 = {
          siblings_only = true;
        };
        MD033 = {
          allowed_elements = [
            "details"
            "summary"
          ];
        };
        default = true;
      };
    };
  };
  minimap = {
    show = "always";
  };
  outline_panel = {
    dock = "left";
  };
  project_panel = {
    dock = "left";
  };
  remove_trailing_whitespace_on_save = true;
  restore_on_startup = "last_session";
  show_whitespaces = "boundary";
  suggest_extensions = false;
  terminal = {
    font_family = "0xProto Nerd Font Mono";
    font_features = {
      calt = true;
      liga = true;
    };
    font_size = 13;
    shell = {
      with_arguments = {
        program = "${config.home.homeDirectory}/.local/bin/herdr-attach";
        args = [ "default" ];
      };
    };
  };
  title_bar = {
    show_sign_in = false;
  };
  theme = {
    dark = "Tokyo Night Moon";
    light = "Catppuccin Latte";
    mode = "system";
  };
  theme_overrides = {
    "Tokyo Night Moon" = {
      "terminal.ansi.background" = "#222436";
      "terminal.background" = "#222436";
      "terminal.bright_foreground" = "#c8d3f5";
      "terminal.dim_foreground" = "#828bb8";
      "terminal.foreground" = "#c8d3f5";
    };
  };
  ui_font_fallbacks = [
    "Koruri"
  ];
  ui_font_family = "0xProto Nerd Font Mono";
  ui_font_features = {
    calt = true;
    liga = true;
  };
  ui_font_size = 15;
}
