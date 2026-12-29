{ inputs, ... }:
{
  dotfiles.modules = {
    # miseが導入するコンパイル済みのバイナリをNixOSで実行するために必要
    nixos.dev.mise.programs.nix-ld.enable = true;

    homeManager.dev.mise =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      {
        programs.mise = {
          enable = true;
          package = inputs.mise.packages.${pkgs.stdenv.hostPlatform.system}.default.overrideAttrs (old: {
            # GitHub ActionsのmacOSのrunnerでテストのプロセスがSIGSEGVで異常終了するため、miseのテストを省略
            doCheck = false;

            # jdx/miseのdefault.nixはaws-lc・zstdをbuildInputsに含めないため、システムのライブラリを使用せずにビルド
            dontCargoUseSystemLibs = true;

            # jdx/miseのdefault.nixは補完スクリプトをインストールしないため、ソースに含まれるzshの補完スクリプトをインストール
            nativeBuildInputs = old.nativeBuildInputs ++ [ pkgs.installShellFiles ];
            postInstall = (old.postInstall or "") + ''
              installShellCompletion --zsh ./completions/_mise
            '';
          });
          enableZshIntegration = true;
          globalConfig.settings = {
            experimental = true;
            not_found_auto_install = false;
            # コンパイル済みのバイナリを使用
            all_compile = false;
            idiomatic_version_file_enable_tools = [ "rust" ];
            # GitHub APIのrate limitを回避するためAccess Tokenを設定
            github.credential_command = "${lib.getExe' pkgs.coreutils "cat"} \"${config.age.secrets.github-access-token.path}\"";
          };
        };

        age.secrets.github-access-token.file = ../../_secrets/github-access-token.age;

        # 非対話シェル用（対話シェルではmise activateがこのディレクトリをPATHから外す）
        home.sessionPath = [ "$HOME/.local/share/mise/shims" ];
      };
  };
}
