{
  dotfiles.modules.nixos.gui.steam =
    { pkgs, ... }:
    {
      programs.steam = {
        enable = true;

        extraCompatPackages = [ pkgs.proton-ge-bin ];
      };
    };
}
