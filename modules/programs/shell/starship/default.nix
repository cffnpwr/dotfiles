{
  dotfiles.modules.homeManager.shell.starship = {
    programs.starship = {
      enable = true;
      enableZshIntegration = true;
      settings = import ./_settings.nix;
    };
  };
}
