{
  dotfiles.modules = {
    nixos.desktop.hyprland = {
      programs.hyprland = {
        enable = true;

        # Noctaliaのsystemdサービスは、Hyprlandではuwsm経由のセッションだけに対応
        withUWSM = true;
      };
    };

    homeManager.desktop.hyprland =
      { lib, pkgs, ... }:
      let
        inherit (lib.generators) mkLuaInline;

        bind = key: action: {
          _args = [
            key
            (mkLuaInline action)
          ];
        };
        bindWith = flags: key: action: {
          _args = [
            key
            (mkLuaInline action)
            flags
          ];
        };

        # serviceモードを終了してから操作を実行
        bindOnce =
          key: action: bind key ''function() hl.dispatch(hl.dsp.submap("reset")) hl.dispatch(${action}) end'';

        # フォーカスのあるウィンドウを拡大（1）・縮小（-1）
        # splitratioは分割の1つ目の領域の比率を増減するため、
        # 意図した方向に変化しない場合は反対方向へ変更し、それでも逆に変化した場合は元に戻す
        resize = direction: ''
          function()
            local window = hl.get_active_window()
            if not window or window.floating then return end
            local function area() return window.size.x * window.size.y end
            local function adjust(delta) hl.dispatch(hl.dsp.layout("splitratio " .. delta)) end
            local direction, step, before = ${toString direction}, 0.05, area()
            local function change() return direction * (area() - before) end
            adjust(direction * step)
            if change() > 0 then return end
            adjust(direction * -2 * step)
            if change() < 0 then adjust(direction * 2 * step) end
          end'';

        closeOthers = ''
          function()
            hl.dispatch(hl.dsp.submap("reset"))
            local current = hl.get_active_window()
            if current then
              for _, window in ipairs(current.workspace:get_windows()) do
                if window.address ~= current.address then
                  hl.dispatch(hl.dsp.window.close({ window = window }))
                end
              end
            end
          end'';

        directions = {
          H = "left";
          J = "down";
          K = "up";
          L = "right";
        };
        forDirections = f: lib.mapAttrsToList f directions;

        # フォーカスの移動に使用するH・J・K・Lを除いた英字と数字
        workspaces =
          map toString (lib.range 1 9) ++ lib.subtractLists (lib.attrNames directions) lib.strings.upperChars;
      in
      lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
        wayland.windowManager.hyprland = {
          enable = true;

          # パッケージとXDGポータルはNixOSのprograms.hyprlandが導入
          package = null;
          portalPackage = null;

          # uwsmのセッション管理と競合するため無効化
          systemd.enable = false;

          settings = {
            monitor = {
              output = "";
              mode = "preferred";
              position = "auto";
              scale = "auto";
            };

            config = {
              general = {
                # ウィンドウの各辺に適用されるため、ウィンドウの間隔は2倍の10になる
                gaps_in = 5;
                gaps_out = 10;
                layout = "dwindle";
              };
              dwindle.preserve_split = true;

              # グループ内のウィンドウを左右のフォーカス移動で切り替える
              binds.movefocus_cycles_groupfirst = true;
            };

            bind =
              forDirections (key: dir: bind "ALT + ${key}" ''hl.dsp.focus({ direction = "${dir}" })'')
              ++ forDirections (
                key: dir:
                bind "ALT + SHIFT + ${key}" ''hl.dsp.window.move({ direction = "${dir}", group_aware = true })''
              )
              ++ lib.concatMap (name: [
                (bind "ALT + ${name}" ''hl.dsp.focus({ workspace = "${name}" })'')
                (bind "ALT + SHIFT + ${name}" ''hl.dsp.window.move({ workspace = "${name}", follow = false })'')
              ]) workspaces
              ++ [
                (bindWith { repeating = true; } "ALT + minus" (resize (-1)))
                (bindWith { repeating = true; } "ALT + equal" (resize 1))
                (bind "ALT + comma" "hl.dsp.group.toggle()")
                (bind "ALT + slash" ''hl.dsp.layout("togglesplit")'')
                (bind "ALT + Tab" ''hl.dsp.focus({ workspace = "previous" })'')
                (bind "ALT + SHIFT + Tab" ''hl.dsp.workspace.move({ monitor = "+1" })'')
                (bind "ALT + SHIFT + Return" ''hl.dsp.workspace.move({ monitor = "+1" })'')
                (bind "ALT + SHIFT + semicolon" ''hl.dsp.submap("service")'')

                (bind "SUPER + T" ''hl.dsp.exec_cmd("uwsm app -- ghostty")'')
                (bind "SUPER + Q" "hl.dsp.window.close()")
                (bind "SUPER + F" "hl.dsp.window.fullscreen()")
                (bind "SUPER + SHIFT + E" ''hl.dsp.exec_cmd("uwsm stop")'')
                (bindWith { mouse = true; } "SUPER + mouse:272" "hl.dsp.window.drag()")
                (bindWith { mouse = true; } "SUPER + mouse:273" "hl.dsp.window.resize()")
              ];
          };

          submaps.service.settings.bind =
            forDirections (
              key: dir:
              bindOnce "ALT + SHIFT + ${key}" ''hl.dsp.window.move({ into_or_create_group = "${dir}" })''
            )
            ++ [
              (bind "BackSpace" closeOthers)
              (bindOnce "Escape" "hl.dsp.reload_config()")
              (bindOnce "F" ''hl.dsp.window.float({ action = "toggle" })'')
            ];
        };
      };
  };
}
