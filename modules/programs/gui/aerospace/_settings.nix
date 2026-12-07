{
  accordion-padding = 30;
  after-login-command = [ ];
  after-startup-command = [ ];
  automatically-unhide-macos-hidden-apps = false;
  config-version = 2;
  default-root-container-layout = "tiles";
  default-root-container-orientation = "auto";
  enable-normalization-flatten-containers = true;
  enable-normalization-opposite-orientation-for-nested-containers = true;
  on-focused-monitor-changed = [
    "move-mouse monitor-lazy-center"
  ];
  persistent-workspaces = [
    "0"
    "1"
    "2"
    "3"
    "4"
    "5"
    "6"
    "7"
    "8"
    "9"
    "A"
    "B"
    "C"
    "D"
    "E"
    "F"
    "G"
    "I"
    "M"
    "N"
    "O"
    "P"
    "Q"
    "R"
    "S"
    "T"
    "U"
    "V"
    "W"
    "X"
    "Y"
    "Z"
  ];
  start-at-login = false;
  gaps = {
    inner = {
      horizontal = 10;
      vertical = 10;
    };
    outer = {
      bottom = 10;
      left = 10;
      right = 10;
      top = 10;
    };
  };
  key-mapping = {
    preset = "qwerty";
  };
  mode = {
    main = {
      binding = {
        alt-1 = "workspace 1";
        alt-2 = "workspace 2";
        alt-3 = "workspace 3";
        alt-4 = "workspace 4";
        alt-5 = "workspace 5";
        alt-6 = "workspace 6";
        alt-7 = "workspace 7";
        alt-8 = "workspace 8";
        alt-9 = "workspace 9";
        alt-a = "workspace A";
        alt-b = "workspace B";
        alt-c = "workspace C";
        alt-comma = "layout accordion horizontal vertical";
        alt-d = "workspace D";
        alt-e = "workspace E";
        alt-equal = "resize smart +50";
        alt-f = "workspace F";
        alt-g = "workspace G";
        alt-h = "focus left";
        alt-i = "workspace I";
        alt-j = "focus down";
        alt-k = "focus up";
        alt-l = "focus right";
        alt-m = "workspace M";
        alt-minus = "resize smart -50";
        alt-n = "workspace N";
        alt-o = "workspace O";
        alt-p = "workspace P";
        alt-q = "workspace Q";
        alt-r = "workspace R";
        alt-s = "workspace S";
        alt-shift-1 = "move-node-to-workspace 1";
        alt-shift-2 = "move-node-to-workspace 2";
        alt-shift-3 = "move-node-to-workspace 3";
        alt-shift-4 = "move-node-to-workspace 4";
        alt-shift-5 = "move-node-to-workspace 5";
        alt-shift-6 = "move-node-to-workspace 6";
        alt-shift-7 = "move-node-to-workspace 7";
        alt-shift-8 = "move-node-to-workspace 8";
        alt-shift-9 = "move-node-to-workspace 9";
        alt-shift-a = "move-node-to-workspace A";
        alt-shift-b = "move-node-to-workspace B";
        alt-shift-c = "move-node-to-workspace C";
        alt-shift-d = "move-node-to-workspace D";
        alt-shift-e = "move-node-to-workspace E";
        alt-shift-enter = "move-workspace-to-monitor --wrap-around next";
        alt-shift-f = "move-node-to-workspace F";
        alt-shift-g = "move-node-to-workspace G";
        alt-shift-h = "move left";
        alt-shift-i = "move-node-to-workspace I";
        alt-shift-j = "move down";
        alt-shift-k = "move up";
        alt-shift-l = "move right";
        alt-shift-m = "move-node-to-workspace M";
        alt-shift-n = "move-node-to-workspace N";
        alt-shift-o = "move-node-to-workspace O";
        alt-shift-p = "move-node-to-workspace P";
        alt-shift-q = "move-node-to-workspace Q";
        alt-shift-r = "move-node-to-workspace R";
        alt-shift-s = "move-node-to-workspace S";
        alt-shift-semicolon = "mode service";
        alt-shift-t = "move-node-to-workspace T";
        alt-shift-tab = "move-workspace-to-monitor --wrap-around next";
        alt-shift-u = "move-node-to-workspace U";
        alt-shift-v = "move-node-to-workspace V";
        alt-shift-w = "move-node-to-workspace W";
        alt-shift-x = "move-node-to-workspace X";
        alt-shift-y = "move-node-to-workspace Y";
        alt-shift-z = "move-node-to-workspace Z";
        alt-slash = "layout tiles horizontal vertical";
        alt-t = "workspace T";
        alt-tab = "workspace-back-and-forth";
        alt-u = "workspace U";
        alt-v = "workspace V";
        alt-w = "workspace W";
        alt-x = "workspace X";
        alt-y = "workspace Y";
        alt-z = "workspace Z";
      };
    };
    service = {
      binding = {
        alt-shift-h = [
          "join-with left"
          "mode main"
        ];
        alt-shift-j = [
          "join-with down"
          "mode main"
        ];
        alt-shift-k = [
          "join-with up"
          "mode main"
        ];
        alt-shift-l = [
          "join-with right"
          "mode main"
        ];
        backspace = [
          "close-all-windows-but-current"
          "mode main"
        ];
        down = "volume down";
        esc = [
          "reload-config"
          "mode main"
        ];
        f = [
          "layout floating tiling"
          "mode main"
        ];
        r = [
          "flatten-workspace-tree"
          "mode main"
        ];
        shift-down = [
          "volume set 0"
          "mode main"
        ];
        up = "volume up";
      };
    };
  };
  on-window-detected = [
    {
      run = "layout floating";
      "if" = {
        app-id = "app.zen-browser.zen";
        window-title-regex-substring = "Little Zen$";
      };
    }
    {
      run = "move-node-to-workspace B";
      "if" = {
        app-id = "app.zen-browser.zen";
      };
    }
    {
      run = "move-node-to-workspace O";
      "if" = {
        app-id = "md.obsidian";
      };
    }
    {
      run = "move-node-to-workspace D";
      "if" = {
        app-id = "com.hnc.Discord";
      };
    }
    {
      run = "move-node-to-workspace M";
      "if" = {
        app-id = "com.microsoft.teams2";
      };
    }
    {
      run = "move-node-to-workspace S";
      "if" = {
        app-id = "com.spotify.client";
      };
    }
    {
      run = "move-node-to-workspace T";
      "if" = {
        app-id = "com.mitchellh.ghostty";
      };
    }
    {
      run = "layout floating";
      "if" = {
        app-id = "com.apple.finder";
      };
    }
    {
      run = "layout floating";
      "if" = {
        app-id = "com.artemchep.keyguard";
      };
    }
  ];
  workspace-to-monitor-force-assignment = {
    "0" = [
      "mi monitor"
      "MSI MP251"
    ];
    "1" = [
      "mi monitor"
      "MSI MP251"
    ];
    "2" = [
      "mi monitor"
      "MSI MP251"
    ];
    "3" = [
      "mi monitor"
      "MSI MP251"
    ];
    "4" = [
      "mi monitor"
      "MSI MP251"
    ];
    "5" = [
      "mi monitor"
      "MSI MP251"
    ];
    "6" = [
      "mi monitor"
      "MSI MP251"
    ];
    "7" = [
      "mi monitor"
      "MSI MP251"
    ];
    "8" = [
      "mi monitor"
      "MSI MP251"
    ];
    "9" = [
      "mi monitor"
      "MSI MP251"
    ];
  };
}
