{ config, ... }:
let
  userCffnpwr = config.dotfiles.users.cffnpwr;
in
{
  dotfiles.modules.nixos.security.openssh-server = {
    services.openssh = {
      enable = true;
      settings = {
        PasswordAuthentication = false;
        KbdInteractiveAuthentication = false;
        PermitRootLogin = "no";
      };
    };

    users.users.${userCffnpwr.username}.openssh.authorizedKeys.keyFiles = [
      ./id_ecdsa_secretive.pub
      ./id_ed25519_sk.pub
    ];
  };
}
