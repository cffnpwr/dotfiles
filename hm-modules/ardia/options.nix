{ lib, pkgs, ... }:
{
  imports = [
    ./intermediate.nix
    ./settings/general.nix
    ./settings/profiles
    ./settings/tabs.nix
    ./settings/appearance.nix
    ./settings/automations.nix
    ./settings/shortcuts.nix
    ./settings/advanced.nix
    ./settings/other.nix
  ];

  options.programs.ardia = {
    enable = lib.mkEnableOption "Ardia";
    package = lib.mkPackageOption pkgs "ardia" { };

    cli = {
      enable = lib.mkEnableOption "Ardia CLI";
      package = lib.mkPackageOption pkgs "ardia-cli" { };
    };

    quitOnActivation = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Quit Ardia before applying changes. Ardia is not reopened afterwards.
        Some changes can only be applied while Ardia is closed.
        When this is off and Ardia is running, those changes are skipped until the next activation.
      '';
    };
  };
}
