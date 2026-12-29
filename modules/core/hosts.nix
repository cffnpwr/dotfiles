{
  inputs,
  config,
  lib,
  ...
}:
let
  # dotfiles.modules.<class>.hosts.<hostname>ごとに構成を生成
  # 読み込むモジュールはホストがimportsで選ぶ
  configurationsOf =
    class: mkSystem:
    lib.mapAttrs
      (
        hostName: host:
        mkSystem {
          modules = [
            host
            { _module.args.hostName = hostName; }
          ];
        }
      )
      # カテゴリを全体で読み込むための__functorはホストではないため除外
      (removeAttrs (config.dotfiles.modules.${class}.hosts or { }) [ "__functor" ]);
in
{
  flake.nixosConfigurations = configurationsOf "nixos" inputs.nixpkgs.lib.nixosSystem;
  flake.darwinConfigurations = configurationsOf "darwin" inputs.nix-darwin.lib.darwinSystem;
}
