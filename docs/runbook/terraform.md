# Terraform

## 初回の構築

1. Cloudflareのダッシュボードで次の権限を持つアカウントのトークンを作成

   - Account API Tokens Write
   - Workers R2 Storage Write
   - Zone Read

2. CI用のageの鍵を作成し、表示された公開鍵を`.sops.yaml`に追加する

   ```sh
   gh api --method PUT repos/cffnpwr/dotfiles/environments/terraform
   key="$(nix shell --inputs-from . nixpkgs#age --command age-keygen 2> /dev/null)"
   grep '^AGE-SECRET-KEY-' <<< "$key" | gh secret set SOPS_AGE_KEY --repo cffnpwr/dotfiles --env terraform
   sed -n 's/^# public key: //p' <<< "$key"
   unset key
   ```

3. `terraform/secrets/`のファイルを`sops edit`で作成する

4. stateを保存するR2 Bucketが無いため、`terraform/backend_override.tf`を作成してローカルのbackendでapplyする

   ```hcl
   terraform {
     backend "local" {}
   }
   ```

   ```sh
   export CLOUDFLARE_API_TOKEN="$(sops decrypt --extract '["CLOUDFLARE_API_TOKEN"]' terraform/secrets/terraform.yaml)"
   mise run tf init
   mise run tf import github_repository_environment.terraform dotfiles:terraform
   mise run tf apply
   ```

5. `terraform/backend_override.tf`を削除し、stateをR2 Bucketへ移行する

   ```sh
   export AWS_ACCESS_KEY_ID="$(printf 'Authorization: Bearer %s' "$CLOUDFLARE_API_TOKEN" |
     curl -fsS -H @- https://api.cloudflare.com/client/v4/accounts/086a84b440e09bc83330fe07f1966f5d/tokens/verify |
     jq -er .result.id)"
   export AWS_SECRET_ACCESS_KEY="$(printf '%s' "$CLOUDFLARE_API_TOKEN" | shasum -a 256 | cut -d ' ' -f 1)"
   mise run tf init -migrate-state
   rm -f terraform/terraform.tfstate terraform/terraform.tfstate.backup
   ```

6. mainブランチに反映する

## environmentの追加

CIのGitHub Appはenvironmentを作成できないため、ローカルで作成してからTerraformに取り込む。

1. environmentを作成する

   ```sh
   gh api --method PUT repos/cffnpwr/dotfiles/environments/<environment>
   ```

2. `terraform/github.tf`にリソースと次の`import`ブロックを追加する。`import`ブロックはapplyの後に削除する

   ```hcl
   import {
     to = github_repository_environment.<リソース名>
     id = "dotfiles:<environment>"
   }
   ```

3. secretを登録する場合は、`environments`への追加と`terraform/secrets/environments/<environment>.yaml`の作成を行なう

4. mainブランチに反映する

## CI用SOPS鍵（SOPS_AGE_KEY）の保管

- `SOPS_AGE_KEY`（ageのポスト量子ハイブリッド秘密鍵）は、GitHub Actions Environment `terraform` と
  Keyguard の Environment `dotfiles-sops`（変数名 `SOPS_AGE_KEY`）の両方に保管する（値は同じ鍵）

ローカルで Keyguard から復号鍵を取り出して sops ファイルを復号する手順（事前に Keyguard をロック解除しておく。
`keyguard` CLI は home-manager により `/etc/profiles/per-user/$USER/bin/keyguard`（PATH 上の `keyguard`）に配置される）:

```sh
keyguard run --environment <ENVIRONMENT_ID> -- mise exec -- sops decrypt terraform/secrets/terraform.yaml
```

`SOPS_AGE_KEY` をローテーションする場合:

1. 新しい age 鍵（`age-keygen` の PQ 鍵）を生成し、公開鍵を `.sops.yaml` の `age1pq...` に差し替える
2. Keyguard の `dotfiles-sops` の `SOPS_AGE_KEY` と GitHub Environment `terraform` の `SOPS_AGE_KEY`
   （`gh secret set SOPS_AGE_KEY --env terraform`）を同じ新秘密鍵に更新する
3. YubiKey identity で `sops updatekeys -y` を3つの sops ファイルに実行し、新しい秘密鍵で `sops decrypt` できることを確認する。
   秘密鍵を端末の標準出力に表示しないこと

## secretの更新

1. `sops edit terraform/secrets/<ファイル>`で値を編集する
2. mainブランチに反映する
