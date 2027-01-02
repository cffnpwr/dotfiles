{
  dotfiles.modules.homeManager.gui.keyguard =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
      home.packages = [
        pkgs.keyguard-bin
        (pkgs.runCommand "keyguard-cli" { } ''
          mkdir -p "$out/bin"
          ln -s ${pkgs.keyguard-bin}/Applications/Keyguard.app/Contents/app/resources/keyguard "$out/bin/keyguard"
        '')
      ];

      programs.mcp.servers.keyguard = {
        command = "${pkgs.keyguard-bin}/Applications/Keyguard.app/Contents/app/resources/keyguard";
        args = [ "mcp" ];
      };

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
            "environments.mcp.enabled" = true;
          };
          mode = "600";
        }
      );
    };
}
