{ inputs, ... }:
{
  dotfiles.modules.homeManager.cli.yazi =
    { lib, pkgs, ... }:
    let
      tomlFormat = pkgs.formats.toml { };
      toFlavor =
        variant: colors:
        lib.nameValuePair "tokyonight-${variant}" (
          pkgs.linkFarm "tokyonight-${variant}.yazi" {
            "flavor.toml" = tomlFormat.generate "flavor.toml" (import ./_flavor.nix colors);
            "tmtheme.xml" =
              "${pkgs.vimPlugins.tokyonight-nvim.src}/extras/sublime/tokyonight_${variant}.tmTheme";
          }
        );
    in
    {
      programs.yazi = {
        enable = true;
        enableZshIntegration = true;
        flavors = lib.mapAttrs' toFlavor (import ./_palettes.nix) // {
          catppuccin-latte = "${inputs.yazi-flavors}/catppuccin-latte.yazi";
        };
        theme.flavor = {
          dark = "tokyonight-moon";
          light = "catppuccin-latte";
        };
      };
    };
}
