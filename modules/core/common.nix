{ config, lib, ... }:
{
  # NixOSとnix-darwinの両方に読み込むモジュール
  options.dotfiles.modules.common = lib.mkOption {
    type = lib.types.lazyAttrsOf lib.types.deferredModule;
    default = { };
  };

  config.flake.modules = {
    nixos = config.dotfiles.modules.common;
    darwin = config.dotfiles.modules.common;
  };
}
