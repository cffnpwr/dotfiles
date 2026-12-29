{
  dotfiles.modules.homeManager.cli.delta = {
    programs.delta = {
      enable = true;
      enableGitIntegration = true;
    };
  };
}
