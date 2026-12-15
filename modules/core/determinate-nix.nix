{ inputs, ... }:
let
  # バイナリキャッシュのURLと公開鍵をflake.nixのnixConfigから取得
  inherit (import ../../flake.nix) nixConfig;
in
{
  flake.modules.darwin.determinate-nix =
    { config, ... }:
    let
      # 信頼済みユーザー
      trustedUsersGroup = config.users.groups.nix-trusted-users;
    in
    {
      imports = [ inputs.determinate.darwinModules.default ];

      determinateNix = {
        enable = true;
        customSettings = {
          trusted-users = [
            "root"
            "@${trustedUsersGroup.name}"
          ];

          inherit (nixConfig) extra-substituters extra-trusted-public-keys;
          extra-trusted-substituters = nixConfig.extra-substituters;
          builders-use-substitutes = true;
        };
      };

      users = {
        groups.nix-trusted-users = {
          gid = 600;
          members = [ config.system.primaryUser ];
          description = "Nix trusted users";
        };
        knownGroups = [ trustedUsersGroup.name ];
      };
    };
}
