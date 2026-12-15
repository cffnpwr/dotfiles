{ inputs, ... }:
{
  flake.modules.homeManager.secrets =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      identity = "${config.xdg.configHome}/age/key.txt";
    in
    {
      imports = [ inputs.agenix.homeManagerModules.default ];

      age.identityPaths = [ identity ];

      # agenixは`KeepAlive.Crashed = false`を設定するため、復号の成功後もlaunchdがエージェントを再実行し続ける
      # TODO: 以下のPRがマージされたら削除
      # ref: <https://github.com/ryantm/agenix/issues/372>
      launchd.agents.activate-agenix.config.KeepAlive.Crashed = lib.mkForce null;

      # age鍵が無い場合だけ、パスフレーズを入力して復号
      home.activation.decryptAgeIdentity = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        if [[ ! -f ${lib.escapeShellArg identity} ]]; then
          run mkdir -p ${lib.escapeShellArg (dirOf identity)}
          run ${lib.getExe pkgs.age} --decrypt --output ${lib.escapeShellArg identity} ${./identity.age}
          run chmod 600 ${lib.escapeShellArg identity}
        fi
      '';
    };
}
