{ inputs, ... }:
let
  # バイナリキャッシュのURLと公開鍵をflake.nixのnixConfigから取得
  inherit (import ../../flake.nix) nixConfig;
in
{
  dotfiles.modules = {
    darwin.core.determinate-nix =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        agenix = config.launchd.daemons.activate-agenix;
        githubToken = config.launchd.daemons.nix-github-access-token;

        waitForGithubTokenActivation = import ./secrets/_wait-for-launchd-job.nix { inherit lib pkgs; };
        waitForAgenixActivation = import ./secrets/_wait-for-launchd-job.nix {
          inherit lib pkgs;
          strict = true;
          environment = {
            inherit (agenix.serviceConfig.EnvironmentVariables) AGENIX_ACTIVATION_DIGEST;
          };
        };
        waitTimeoutSeconds = 60;

        # 信頼済みユーザー
        trustedUsersGroup = config.users.groups.nix-trusted-users;

        # Nixは`access-tokens`の設定のみでトークンを読み込むため、agenixのmount pointにトークンを含む設定ファイルの実体を配置
        githubAccessTokenConfPath = "${config.age.secretsMountPoint}/nix-github-access-token.conf";
      in
      {
        imports = [ inputs.determinate.darwinModules.default ];

        determinateNix = {
          enable = true;
          customSettings = {
            trusted-users = [
              "root"
              "@${trustedUsersGroup.name}"
            ];

            inherit (nixConfig) extra-substituters extra-trusted-public-keys;
            extra-trusted-substituters = nixConfig.extra-substituters;
            builders-use-substitutes = true;
          };
        };

        users = {
          groups.nix-trusted-users = {
            gid = 600;
            members = [ config.system.primaryUser ];
            description = "Nix trusted users";
          };
          knownGroups = [ trustedUsersGroup.name ];
        };

        age.secrets.github-access-token = {
          file = ../_secrets/github-access-token.age;
        };

        # GitHub APIのrate limitを回避するためAccess Tokenを設定
        environment.etc."nix/nix.custom.conf".text = lib.mkAfter ''
          !include ${githubAccessTokenConfPath}
        '';

        launchd.daemons.nix-github-access-token = {
          path = [ pkgs.coreutils ];
          script = ''
            set -euo pipefail
            umask 027

            # launchdはジョブの読み込み順・起動順を保証しないため、設定ファイルの作成前にagenixの復号を待機
            ${waitForAgenixActivation} ${lib.escapeShellArg "system/${agenix.serviceConfig.Label}"} ${toString waitTimeoutSeconds}

            token=$(<${lib.escapeShellArg config.age.secrets.github-access-token.path})
            tmp=$(mktemp ${lib.escapeShellArg "${githubAccessTokenConfPath}.XXXXXX"})
            trap 'rm -f "$tmp"' EXIT
            printf 'access-tokens = github.com=%s\n' "$token" > "$tmp"
            chgrp ${lib.escapeShellArg trustedUsersGroup.name} "$tmp"
            chmod 0440 "$tmp"
            mv -f "$tmp" ${lib.escapeShellArg githubAccessTokenConfPath}
          '';
          serviceConfig = {
            RunAtLoad = true;
            # agenixの復号が時間内に完了しなければ失敗で終了してlaunchdで再実行
            KeepAlive.SuccessfulExit = false;
          };
        };

        # activation時に設定ファイルの作成完了まで待機
        dotfiles.system.activationScript.waitForNixGithubAccessToken =
          lib.stringAfter [ "waitForAgenix" ]
            ''
              echo "waiting for github access token configuration file for Nix to be created..." >&2
              ${waitForGithubTokenActivation} ${lib.escapeShellArg "system/${githubToken.serviceConfig.Label}"} ${toString waitTimeoutSeconds}
            '';
      };

    nixos.core.determinate-nix = {
      imports = [ inputs.determinate.nixosModules.default ];

      nix.settings = {
        trusted-users = [
          "root"
          "@wheel"
        ];

        inherit (nixConfig) extra-substituters extra-trusted-public-keys;
        extra-trusted-substituters = nixConfig.extra-substituters;
        builders-use-substitutes = true;
      };
    };
  };
}
