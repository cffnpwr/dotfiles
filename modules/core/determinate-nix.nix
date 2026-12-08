{ inputs, ... }:
let
  # バイナリキャッシュのURLと公開鍵をflake.nixのnixConfigから取得
  inherit (import ../../flake.nix) nixConfig;
in
{
  flake.modules.darwin.determinate-nix =
    { config, ... }:
    {
      imports = [ inputs.determinate.darwinModules.default ];

      determinateNix = {
        enable = true;
        customSettings = {
          trusted-users = [
            "root"
            config.system.primaryUser
          ];

          inherit (nixConfig) extra-substituters extra-trusted-public-keys;
          extra-trusted-substituters = nixConfig.extra-substituters;
          builders-use-substitutes = true;
        };
      };
    };
}
