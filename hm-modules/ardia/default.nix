{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (cfg) intermediate;
  inherit (pkgs.stdenv.hostPlatform) isDarwin isLinux;

  cfg = config.programs.ardia;
  jsonFormat = pkgs.formats.json { };

  setting = import ./schema.nix { inherit lib pkgs; };
  declaredSettings = setting.removeNulls intermediate.config;
  undeclaredKeys = lib.subtractLists (lib.attrNames intermediate.config) setting.schemaKeys;

  configFile =
    pkgs.runCommand "ardia-config.json"
      {
        nativeBuildInputs = [ pkgs.check-jsonschema ];
        source = jsonFormat.generate "ardia-config-unchecked.json" { settings = declaredSettings; };
      }
      ''
        check-jsonschema --schemafile ${./config.schema.json} "$source"
        cp "$source" "$out"
      '';
  applyState = pkgs.callPackage ./apply_state/package.nix { };
  configFilePath = if isDarwin then "ardia/config.json" else "ardia/config/config.json";

  # Linuxのardiaは小文字の単語で始まる引数を$ARDIA_CLI_HOME/current/bin/ardiaへ委譲
  linuxPackageWithCli =
    let
      cliHome = pkgs.linkFarm "ardia-cli-home" [
        {
          name = "current";
          path = cfg.cli.package;
        }
      ];
    in
    pkgs.symlinkJoin {
      name = "${cfg.package.name}-with-cli";
      paths = [ cfg.package ];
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
        assertion = undeclaredKeys == [ ];
        message = "Ardia settings missing from settings: ${toString undeclaredKeys}";
      }
      {
        assertion = isLinux -> !cfg.quitOnActivation;
        message = "programs.ardia.quitOnActivation is not supported on Linux.";
      }
      {
        assertion = isLinux -> cfg.profiles.extensions == { };
        message = "programs.ardia.profiles.extensions is not supported on Linux.";
      }
    ];

    home = {
      packages =
        if isLinux && cfg.cli.enable then
          [ linuxPackageWithCli ]
        else
          [ cfg.package ] ++ lib.optional cfg.cli.enable cfg.cli.package;

      activation.ardiaState =
        let
          inherit (intermediate) state;

          sessionSettings = jsonFormat.generate "ardia-session-settings.json" (
            setting.removeNulls state.sessionSettings
          );
          profiles = jsonFormat.generate "ardia-profiles.json" state.profiles;
          preferences = jsonFormat.generate "ardia-preferences.json" (setting.removeNulls state.preferences);
          extensions = jsonFormat.generate "ardia-extensions.json" state.extensions;
        in
        # 適用プログラムはLinuxのデータディレクトリをXDG_CONFIG_HOMEから決定
        lib.hm.dag.entryAfter [ "writeBoundary" ] ''
          ${lib.optionalString isLinux "XDG_CONFIG_HOME=${lib.escapeShellArg config.xdg.configHome}"} run ${lib.getExe applyState} \
            --session-settings ${sessionSettings} \
            --profiles ${profiles} \
            --preferences ${preferences} \
            --extensions ${extensions} \
            ${lib.optionalString cfg.quitOnActivation "--quit-running"}
        '';
    };

    xdg.configFile.${configFilePath} = lib.mkIf (declaredSettings != { }) {
      source = configFile;
    };
  };
}
