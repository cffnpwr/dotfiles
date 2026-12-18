{
  flake.modules.homeManager.ardia =
    { lib, pkgs, ... }:
    {
      # TODO: hm-modulesが3つ以上になったらファイルごとのimportをやめて共通化
      imports = [ ../../../hm-modules/ardia ];

      programs.ardia.enable = true;

      # Ardiaが自身を更新すると、次回の適用でNixのバージョンへ戻り、新しいChromiumが使用したプロファイルを開けなくなるため自動更新を無効化
      targets.darwin.defaults."com.ardia.browser" = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
        SUEnableAutomaticChecks = false;
        SUAutomaticallyUpdate = false;
      };
    };
}
