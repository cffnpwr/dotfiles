{
  flake.modules = {
    darwin.base = {
      system.stateVersion = "7";
    };

    nixos.base = {
      system.stateVersion = "26.11";
    };

    homeManager.base = {
      home.stateVersion = "26.11";
    };
  };
}
