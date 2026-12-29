{ config, lib, ... }:
let
  # <category>.<name>の形でモジュールを分類
  categoriesType = lib.types.lazyAttrsOf (lib.types.lazyAttrsOf lib.types.deferredModule);

  # カテゴリを、全モジュールを読み込むモジュールとしても、個別のモジュールの属性セットとしても使えるようにする
  # モジュールシステムは__functorを持つ属性セットを関数のモジュールとして扱う
  toCategory =
    members:
    members
    // {
      __functor = _self: _args: { imports = builtins.attrValues members; };
    };

  classOption = lib.mkOption {
    type = categoriesType;
    default = { };
    apply = lib.mapAttrs (_category: toCategory);
  };
in
{
  options.dotfiles.modules = {
    darwin = classOption;
    nixos = classOption;
    homeManager = classOption;

    # NixOSとnix-darwinの両方に定義するモジュール
    common = lib.mkOption {
      type = categoriesType;
      default = { };
    };
  };

  config.dotfiles.modules = {
    nixos = config.dotfiles.modules.common;
    darwin = config.dotfiles.modules.common;
  };
}
