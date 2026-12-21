{ lib, ... }:
{
  imports = [
    ./intermediate.nix
    ./settings/general.nix
    ./settings/profiles.nix
    ./settings/tabs.nix
    ./settings/appearance.nix
    ./settings/shortcuts.nix
    ./settings/advanced.nix
  ];

  options.programs.ardia = {
    enable = lib.mkEnableOption "Ardia";

    cli.enable = lib.mkEnableOption "Ardia CLI";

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
