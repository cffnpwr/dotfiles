{
  dotfiles.modules.homeManager.container.docker =
    { pkgs, ... }:
    {
      # CLIのみを導入
      home.packages = [ pkgs.docker-client ];
    };
}
