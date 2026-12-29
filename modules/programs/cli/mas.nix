{
  # brew bundleはmasAppsの処理にHomebrewで導入したmasを要求するためhomebrewでmasを導入
  dotfiles.modules.darwin.cli.mas = {
    homebrew.brews = [ "mas" ];
  };
}
