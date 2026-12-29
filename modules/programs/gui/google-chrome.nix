{
  dotfiles.modules.homeManager.gui.google-chrome =
    { lib, pkgs, ... }:
    # home-managerはLinuxのGoogle Chromeに対するextensionsの設定をassertionで拒否するためmacOSに限定
    lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
      programs.google-chrome = {
        enable = true;

        extensions = [
          "fcoeoabgfenejglbffodgkkbkcdhcgfn" # Claude
        ];
      };
    };
}
