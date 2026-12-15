{ inputs, ... }:
{
  flake.modules = {
    darwin.secrets =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        daemon = config.launchd.daemons.activate-agenix;

        waitForLaunchdJob = import ./_wait-for-launchd-job.nix { inherit lib pkgs; };
        waitTimeoutSeconds = 60;
      in
      {
        imports = [ inputs.agenix.darwinModules.default ];

        # agenix activation scriptの更新検知のためProgramArgumentsのハッシュ値を環境変数に設定
        launchd.daemons.activate-agenix.serviceConfig.EnvironmentVariables.AGENIX_ACTIVATION_DIGEST =
          builtins.hashString "sha256" (builtins.toJSON daemon.serviceConfig.ProgramArguments);

        # activation時にagenix activationの完了を待機
        dotfiles.system.activationScript.waitForAgenix = lib.mkIf (config.age.secrets != { }) ''
          echo "waiting for agenix activation finished..." >&2
          ${waitForLaunchdJob} ${lib.escapeShellArg "system/${daemon.serviceConfig.Label}"} ${toString waitTimeoutSeconds}
        '';
      };

    homeManager.secrets =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        identity = "${config.xdg.configHome}/age/key.txt";

        agent = config.launchd.agents.activate-agenix;

        waitForAgenixActivation = import ./_wait-for-launchd-job.nix { inherit lib pkgs; };
        waitTimeoutSeconds = 60;
      in
      {
        imports = [ inputs.agenix.homeManagerModules.default ];

        age.identityPaths = [ identity ];

        # agenixは`KeepAlive.Crashed = false`を設定するため、復号の成功後もlaunchdがエージェントを再実行し続ける
        # TODO: 以下のPRがマージされたら削除
        # ref: <https://github.com/ryantm/agenix/issues/372>
        launchd.agents.activate-agenix.config.KeepAlive.Crashed = lib.mkForce null;

        home.activation.waitForAgenixActivation =
          lib.mkIf (pkgs.stdenv.hostPlatform.isDarwin && agent.enable)
            (
              lib.hm.dag.entryAfter [ "setupLaunchAgents" "decryptAgeIdentity" ] ''
                verboseEcho "waiting for agenix activation finished..."
                run ${waitForAgenixActivation} ${lib.escapeShellArg "${agent.domain}/"}"$UID"/${lib.escapeShellArg agent.config.Label} ${toString waitTimeoutSeconds}
              ''
            );

        # age鍵が無い場合だけ、パスフレーズを入力して復号
        home.activation.decryptAgeIdentity = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
          if [[ ! -f ${lib.escapeShellArg identity} ]]; then
            run mkdir -p ${lib.escapeShellArg (dirOf identity)}
            run ${lib.getExe pkgs.age} --decrypt --output ${lib.escapeShellArg identity} ${./identity.age}
            run chmod 600 ${lib.escapeShellArg identity}
          fi
        '';
      };
  };
}
