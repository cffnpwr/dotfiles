# すべてのシークレットをPEM形式で暗号化
builtins.mapAttrs (_: rule: rule // { armor = true; }) { }
