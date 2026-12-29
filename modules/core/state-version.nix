{
  dotfiles.modules = {
    darwin.core.state-version = {
      system.stateVersion = 7;
    };

    nixos.core.state-version = {
      system.stateVersion = "26.11";
    };

    homeManager.core.state-version = {
      home.stateVersion = "26.11";
    };
  };
}
