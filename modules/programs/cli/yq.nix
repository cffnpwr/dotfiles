{
  dotfiles.modules.homeManager.cli.yq =
    { pkgs, ... }:
    {
      home.packages = [ pkgs.yq-go ];
    };
}
