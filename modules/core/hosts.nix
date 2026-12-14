{
  inputs,
  config,
  lib,
  ...
}:
let
  prefix = "hosts/";
  isHost = lib.hasPrefix prefix;

  # flake.modules.<class>."hosts/<hostname>"ごとにホスト以外の全モジュールを加えた構成を生成
  configurationsOf =
    class: mkSystem:
    let
      modules = config.flake.modules.${class};
      shared = builtins.attrValues (lib.filterAttrs (name: _: !isHost name) modules);
    in
    lib.mapAttrs' (
      name: host:
      let
        hostName = lib.removePrefix prefix name;
      in
      lib.nameValuePair hostName (mkSystem {
        modules = shared ++ [
          host
          { _module.args.hostName = hostName; }
        ];
      })
    ) (lib.filterAttrs (name: _: isHost name) modules);
in
{
  flake.nixosConfigurations = configurationsOf "nixos" inputs.nixpkgs.lib.nixosSystem;
  flake.darwinConfigurations = configurationsOf "darwin" inputs.nix-darwin.lib.darwinSystem;
}
