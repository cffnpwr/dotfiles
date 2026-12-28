{
  config,
  lib,
  pkgs,
  ...
}:
let
  setting = import ../schema.nix { inherit lib pkgs; };
  cfg = config.programs.ardia.shortcuts;
in
{
  options.programs.ardia.shortcuts = {
    keyboard = setting.schemaOptions {
      shortcuts = ''
        Keyboard shortcut of each command, keyed by command id, such as `cmd+shift+t` or `⇧⌘T`.
        An empty string leaves the command without a shortcut.
      '';
    };

    clicks = setting.schemaOptions {
      peekModifier = "Modifier that opens a clicked link in Peek.";
    };
  };

  config.programs.ardia.intermediate = {
    config = setting.schemaValues [
      cfg.keyboard
      cfg.clicks
    ];
  };
}
