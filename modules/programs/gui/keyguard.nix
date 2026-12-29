{
  dotfiles.modules.homeManager.gui.keyguard =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
      home.packages = [ pkgs.keyguard-bin ];

      launchd.agents.keyguard = {
        enable = true;
        config = {
          Label = "com.artemchep.keyguard";
          ProgramArguments = [
            "${config.home.homeDirectory}/${config.targets.darwin.copyApps.directory}/Keyguard.app/Contents/MacOS/Keyguard"
          ];
          RunAtLoad = true;
          KeepAlive = false;
        };
      };

      # アプリがsettingsを書き換えるため、宣言したキーだけを上書き
      home.activation.keyguardSettings = lib.hm.dag.entryAfter [ "linkGeneration" ] (
        lib.hm.generators.mkImpureConfigMerger {
          inherit pkgs;
          format = "json";
          empty = "{}";
          jqOperation = "$dynamic * $static";
          path = "${config.home.homeDirectory}/Library/Application Support/keyguard/settings";
          staticSettings = (pkgs.formats.json { }).generate "keyguard-settings" {
            "cli.enabled" = true;
          };
          mode = "600";
        }
      );
    };
}
