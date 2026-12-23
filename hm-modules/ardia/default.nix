{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (cfg) intermediate;
  inherit (pkgs.stdenv.hostPlatform) isLinux;

  cfg = config.programs.ardia;
  jsonFormat = pkgs.formats.json { };

  setting = import ./schema.nix { inherit lib pkgs; };
  declaredSettings = setting.removeNulls intermediate.config;

  configFile = jsonFormat.generate "ardia-config.json" (
    {
      settings = declaredSettings;
    }
    // lib.optionalAttrs (cfg.appearance.theme != null) { inherit (cfg.appearance) theme; }
  );
  applyState = pkgs.callPackage ./apply_state/package.nix { };

  # Linuxのardiaは小文字の単語で始まる引数を$ARDIA_CLI_HOME/current/bin/ardiaへ委譲
  linuxPackageWithCli =
    let
      cliHome = pkgs.linkFarm "ardia-cli-home" [
        {
          name = "current";
          path = pkgs.ardia-cli;
        }
      ];
    in
    pkgs.symlinkJoin {
      name = "${pkgs.ardia.name}-with-cli";
      paths = [ pkgs.ardia ];
      nativeBuildInputs = [ pkgs.makeWrapper ];
      postBuild = ''
        wrapProgram "$out/bin/ardia" --set ARDIA_CLI_HOME ${cliHome}
      '';
    };
in
{
  imports = [ ./options.nix ];

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = isLinux -> !cfg.quitOnActivation;
        message = "programs.ardia.quitOnActivation is not supported on Linux.";
      }
      {
        assertion = isLinux -> cfg.profiles.extensions == { };
        message = "programs.ardia.profiles.extensions is not supported on Linux.";
      }
    ];

    # Ardia CLIが有効な場合、デフォルトでCLI制御を有効化
    programs.ardia.advanced.commandLineAndAutomation.cliControl = lib.mkIf cfg.cli.enable (
      lib.mkDefault true
    );

    home = {
      packages =
        if isLinux && cfg.cli.enable then
          [ linuxPackageWithCli ]
        else
          [ pkgs.ardia ] ++ lib.optional cfg.cli.enable pkgs.ardia-cli;

      activation.ardiaState =
        let
          inherit (intermediate) state;

          declaredSessionSettings = setting.removeNulls state.sessionSettings;
          sessionSettings = jsonFormat.generate "ardia-session-settings.json" declaredSessionSettings;
          undeclaredSettingDefaults = jsonFormat.generate "ardia-undeclared-setting-defaults.json" (
            removeAttrs setting.schemaDefaults (
              lib.attrNames declaredSettings ++ lib.attrNames declaredSessionSettings
            )
          );
          profiles = jsonFormat.generate "ardia-profiles.json" state.profiles;
          preferences = jsonFormat.generate "ardia-preferences.json" (setting.removeNulls state.preferences);
          extensions = jsonFormat.generate "ardia-extensions.json" state.extensions;
        in
        # 適用プログラムはLinuxのデータディレクトリをXDG_DATA_HOMEから決定
        lib.hm.dag.entryAfter [ "writeBoundary" ] ''
          ${lib.optionalString isLinux "XDG_DATA_HOME=${lib.escapeShellArg config.xdg.dataHome}"} run ${lib.getExe applyState} \
            --session-settings ${sessionSettings} \
            --undeclared-setting-defaults ${undeclaredSettingDefaults} \
            --profiles ${profiles} \
            --preferences ${preferences} \
            --extensions ${extensions} \
            ${lib.optionalString cfg.quitOnActivation "--quit-running"}
        '';

      # ArdiaはXDG_CONFIG_HOMEを参照せず、ホームディレクトリの.config/ardiaを読み込む
      file = {
        ".config/ardia/config.json" = lib.mkIf (declaredSettings != { } || cfg.appearance.theme != null) {
          source = configFile;
        };
      }
      // lib.mapAttrs' (
        name: theme:
        lib.nameValuePair ".config/ardia/themes/${name}.json" {
          source = jsonFormat.generate "ardia-theme-${name}.json" theme;
        }
      ) cfg.appearance.themes;
    };
  };
}
