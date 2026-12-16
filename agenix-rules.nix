let
  identity = "age187rfgkna3ch3vlhgmc90vhp0fyllwetauww8yx7gs07h24ev5cfq5hrnez";
  hosts.cpwr-mba5 = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPtjD1KaBunZTLSnK44vtEBUHP/6bn65T5JZGD5lEpVI";
in
# すべてのシークレットをPEM形式で暗号化
builtins.mapAttrs (_: rule: rule // { armor = true; }) {
  "modules/programs/security/openssh/_secrets/id_ed25519_sk.age" = {
    publicKeys = [ identity ];
  };
  "modules/_secrets/github-access-token.age" = {
    publicKeys = [
      identity
      hosts.cpwr-mba5
    ];
  };
}
