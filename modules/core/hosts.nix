{
  inputs,
  config,
  lib,
  ...
}:
let
  prefix = "hosts/";
  isHost = lib.hasPrefix prefix;

  # flake.modules.<class>."hosts/<hostname>"ごとに構成を生成
  # 読み込むモジュールはホストがimportsで選ぶ
  configurationsOf =
    class: mkSystem:
    lib.mapAttrs' (
      name: host:
      let
        hostName = lib.removePrefix prefix name;
      in
      lib.nameValuePair hostName (mkSystem {
        modules = [
          host
          { _module.args.hostName = hostName; }
        ];
      })
    ) (lib.filterAttrs (name: _: isHost name) config.flake.modules.${class});
in
{
  flake.nixosConfigurations = configurationsOf "nixos" inputs.nixpkgs.lib.nixosSystem;
  flake.darwinConfigurations = configurationsOf "darwin" inputs.nix-darwin.lib.darwinSystem;
}
