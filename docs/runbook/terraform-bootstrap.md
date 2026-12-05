# Terraformのbootstrap

`terraform/bootstrap/`をローカルでapplyして、CIが使うリソースを作成する。

## Prerequisites

- `mise install`でツールをインストール済み
- `gh auth login`でGitHubにログイン済み

## Terraformのroot

CIのapplyでは作成・更新できないリソースを`terraform/bootstrap/`に分け、ローカルからapplyする。
`terraform/bootstrap/`が管理するリソースは次の3種類である。

- CIのplan・applyの実行に必要なリソース（tfstate用のR2 Bucket・`terraform-plan`と`terraform-apply`のsecretとvariable・CIのplanが使うCloudflareのトークン）
- GitHubのenvironment。environmentの作成にはGitHub AppのAdministrationの権限が必要で、CIのapply用のGitHub Appはこの権限を持たない
- Terraformの外で作成した値を登録するsecretとvariable

`terraform/`が作成したリソースの値から作るsecretは`terraform/`が管理する。

| root | 実行する場所 | 管理するリソース |
| --- | --- | --- |
| `terraform/bootstrap/` | ローカル | tfstate用のR2 Bucket・GitHubのenvironment・CIの認証情報・CIのplanが使うCloudflareのトークン・`flake-lock`のsecretとvariable・`nix-cache`の`NIX_SIGNING_KEY` |
| `terraform/` | CI | Nixのバイナリキャッシュ用のR2 Bucket・custom domain・アップロード用のトークン・`nix-cache`のR2の認証情報のsecret |

tfstateはR2 Bucketの`dotfiles-tfstate`にSSE-Cで暗号化した状態で保存する。

## 用意するもの

### GitHub App

CIは3つのGitHub Appのトークンを使う。
CIのplan・applyはcffnpwr/home-iacのCIと共有する2つのGitHub Appを使う。
2つのGitHub Appの定義はcffnpwr/actionsの[`modules/github-app/apps/`](https://github.com/cffnpwr/actions/tree/main/modules/github-app/apps)にある。
`.github/workflows/flake-lock.yaml`は、RenovateのPRに`flake.lock`の更新をコミットするためにGitHub Appを使う。
このGitHub AppにはContentsの書き込み権限が必要である。

| 種類 | GitHub App | Client IDと秘密鍵の登録先 |
| --- | --- | --- |
| `plan` | `cffnpwr-terraform-plan` | `terraform-plan`の`PLAN_APP_CLIENT_ID`・`PLAN_APP_PRIVATE_KEY` |
| `apply` | `cffnpwr-terraform-apply` | `terraform-apply`の`APPLY_APP_CLIENT_ID`・`APPLY_APP_PRIVATE_KEY` |
| `flake-lock` | `cffnpwr-update-bot` | `flake-lock`の`FLAKE_LOCK_APP_CLIENT_ID`・`FLAKE_LOCK_APP_PRIVATE_KEY` |

`renovate.json`の`gitIgnoredAuthors`には`cffnpwr-update-bot`のbotユーザーのメールアドレスを書いている。
`flake-lock`で別のGitHub Appを使う場合は、`gitIgnoredAuthors`をそのGitHub Appのbotユーザーのメールアドレスに変更する。

plan・apply用のGitHub Appが無い場合はcffnpwr/actionsの[create-github-app](https://github.com/cffnpwr/actions/tree/main/modules/github-app)の手順で作成する。
GitHub Appが既にある場合は3つのGitHub Appごとに次の手順を行なう。

1. GitHub Appのinstallationに`dotfiles`を追加する。
   個人アカウントのinstallationにはAPIでリポジトリを追加できないため、設定画面で行なう
   1. GitHubの「Settings」で「Applications」を開き、「Installed GitHub Apps」を選ぶ
   2. 対象のGitHub Appの「Configure」を選ぶ
   3. 「Repository access」で「Only select repositories」を選び、「Select repositories」で`dotfiles`を追加する
   4. 「Save」を選ぶ
2. GitHub Appの設定画面の「Key pairs」で「New key」を選び、dotfiles用の秘密鍵を作成する
3. GitHub Appの設定画面に表示されたClient IDを、`terraform/bootstrap/github.tf`の`variables`に書く

### Cloudflareのトークン

Cloudflareのダッシュボードでアカウントのトークン（Account API Tokens）を2つ作成する。
`terraform-bootstrap`はアカウントのトークンの検証APIでトークンのIDを取得するため、アカウントのトークン以外は使えない。
CIのapply用のトークンにはAccount API Tokens Writeの権限が必要である。
APIで作成したトークンにはこの権限を付けられないため、CIのapply用のトークンもダッシュボードで作成する。

bootstrap用のトークンには`terraform/bootstrap/`が管理するリソースに合わせて次の権限を付ける。

| 権限 | 使うリソース |
| --- | --- |
| Account API Tokens Write | CIのplan用のトークンの作成・権限グループの取得 |
| Workers R2 Storage Write | tfstate用のR2 Bucket・bootstrapのstate |
| Zone Read | `cffnpwr.dev`のゾーンの取得 |

CIのapply用のトークンには`terraform/`が管理するリソースに合わせて次の権限を付ける。

| 権限 | 使うリソース |
| --- | --- |
| Account API Tokens Write | アップロード用のトークンの作成・権限グループの取得 |
| Workers R2 Storage Write | Nixのバイナリキャッシュ用のR2 Bucket・`terraform/`のstate |
| Zone Read | `cffnpwr.dev`のゾーンの取得 |

custom domain・Object lifecycles・Bucket locksの設定に必要な権限は、CloudflareのAPIのドキュメントに記載がない。

### SSE-Cの鍵

bootstrapのstateを暗号化するSSE-Cの鍵は、`terraform/bootstrap/sse-customer-key.age`にageで暗号化して置く。
初回のapplyの前に次のコマンドで鍵を生成する。
宛先（recipient）は`terraform/bootstrap/recipients.yaml`のConfigMapの`data["recipients.txt"]`に1行ずつ書いてある。
生成した`sse-customer-key.age`はコミットする。

```sh
mise run tf:bootstrap:generate-sse-customer-key
```

### ageのidentityファイル

`terraform-bootstrap`は`AWS_SSE_CUSTOMER_KEY`が未設定の場合に`sse-customer-key.age`を復号してSSE-Cの鍵にする。
復号には`AGE_IDENTITY_FILE`のidentityファイルを使う。
`AGE_IDENTITY_FILE`の相対パスはリポジトリのルートを基準にする。

`recipients.txt`の宛先は次の2つで、どちらか1つのidentityがあれば復号できる。

| 宛先の接頭辞 | 鍵の場所 | identityファイルの作り方 |
| --- | --- | --- |
| `age1yubikey1` | YubiKeyのPIVの鍵 | YubiKeyを接続し、`age-plugin-yubikey --identity > <ファイル>`を実行する |
| `age1tag1` | 鍵を作成したMacのSecure Enclave | `age-plugin-se keygen -o <ファイル>`で鍵を作成したときの`<ファイル>`を使う |

identityファイルだけでは復号できず、参照先の鍵が必要である。
このため、YubiKeyを使う場合は鍵のあるYubiKeyを接続して`mise run tf:bootstrap`を実行する。
Secure Enclaveを使う場合は、鍵を作成したMacで`mise run tf:bootstrap`を実行する。

### Nixの署名鍵

CIがNixのバイナリキャッシュにアップロードするストアパスは、Nixの署名鍵で署名する。
次のコマンドで秘密鍵を生成し、公開鍵を表示する。
`--key-name`の値は公開鍵の接頭辞になる。

```sh
nix key generate-secret --key-name nix-cache.cffnpwr.dev-1 > <秘密鍵のパス>
nix key convert-secret-to-public < <秘密鍵のパス>
```

秘密鍵は[secretの暗号化](#secretの暗号化)の手順で`nix-cache`の`NIX_SIGNING_KEY`として暗号化する。
リポジトリに置く暗号文からは秘密鍵を取り出せないため、秘密鍵は別の場所に保管する。
公開鍵は`flake.nix`の`nixConfig`の`extra-trusted-public-keys`に書く。

## 環境変数

`mise run tf:bootstrap`はcffnpwr/actionsの`terraform-bootstrap`を経由して`terraform`を実行する。
`terraform-bootstrap`は`CLOUDFLARE_API_TOKEN`のトークンからS3 backendの認証情報を作る。
タスクは`go run`で`terraform-bootstrap`を実行するため、`terraform`が0以外の終了ステータスで終了すると、タスクは終了ステータス1で終了する。

| 環境変数 | 内容 |
| --- | --- |
| `CLOUDFLARE_API_TOKEN` | bootstrap用のCloudflareのトークン |
| `AGE_IDENTITY_FILE` | `sse-customer-key.age`を復号するageのidentityファイルのパス（`AWS_SSE_CUSTOMER_KEY`を設定する場合は不要） |

GitHub providerは`TF_VAR_github_token`・`GITHUB_TOKEN`環境変数のトークンを使う。
どちらも未設定の場合は`gh auth token`のトークンを使う。

## secretの暗号化

Terraformの外で作成した値を登録するsecretは、登録先のenvironmentの公開鍵で暗号化した値をリポジトリに置く。
`terraform/bootstrap/`は暗号化した値をそのままGitHubに登録するため、stateに平文は保存されない。
暗号化した値を復号できるのはGitHubだけである。

| environment | secret | 値 |
| --- | --- | --- |
| `terraform-plan` | `PLAN_APP_PRIVATE_KEY` | plan用のGitHub Appの秘密鍵 |
| `terraform-apply` | `CLOUDFLARE_API_TOKEN` | CIのapply用のCloudflareのトークン |
| `terraform-apply` | `APPLY_APP_PRIVATE_KEY` | apply用のGitHub Appの秘密鍵 |
| `flake-lock` | `FLAKE_LOCK_APP_PRIVATE_KEY` | flake.lockの更新用のGitHub Appの秘密鍵 |
| `nix-cache` | `NIX_SIGNING_KEY` | Nixの署名鍵の秘密鍵 |

次のコマンドは標準入力の値を暗号化し、`terraform/bootstrap/secrets/environments/<environment>/<secret>.json`に書き込む。
標準入力の末尾の改行はsecretの値に含めない。
生成したファイルはコミットする。

```sh
mise run tf:bootstrap:seal-secret --environment <environment> --name <secret> < <値のファイルのパス>
```

タスクはcffnpwr/actionsの[`seal-github-secret`](https://github.com/cffnpwr/actions/tree/main/modules/github-app)を実行する。
`seal-github-secret`はGitHubのトークンを`GH_TOKEN`環境変数・`GITHUB_TOKEN`環境変数・`gh`の設定ファイルの順に探す。

公開鍵はenvironmentごとに異なるため、暗号化の前に登録先のenvironmentが存在している必要がある。
secretを追加する場合は、`terraform/bootstrap/github.tf`の`encrypted_secrets`にも`<environment>/<secret>`を追加する。

`--environment`を省略すると、repository secretとしてリポジトリの公開鍵で暗号化し、`terraform/bootstrap/secrets/repository/<secret>.json`に書き込む。
repository secretを追加する場合は、`terraform/bootstrap/github.tf`の`repository_encrypted_secrets`にsecretの名前を追加する。

## 初回のapply

bootstrapのstateを保存するR2 Bucketはbootstrapが作成する。
そのため、初回はローカルのbackendでapplyし、applyの後にstateをR2 Bucketへ移す。

1. [用意するもの](#用意するもの)を用意し、[環境変数](#環境変数)を設定する

2. `terraform/bootstrap/backend_override.tf`に次の内容を記載する。
   このファイルは`terraform/.gitignore`の`*_override.tf`でGitの管理から除外されている

   ```hcl
   terraform {
     backend "local" {}
   }
   ```

3. bootstrapを初期化し、environmentだけをapplyする。
   secretの暗号化にはenvironmentの公開鍵が必要なため、environmentを先に作成する

   ```sh
   mise run tf:bootstrap init
   mise run tf:bootstrap apply \
     -target=github_repository_environment.terraform_plan \
     -target=github_repository_environment.terraform_apply \
     -target=github_repository_environment.nix_cache \
     -target=github_repository_environment.flake_lock
   ```

4. [secretの暗号化](#secretの暗号化)の表のsecretをすべて暗号化する

5. bootstrapの残りのリソースをapplyする

   ```sh
   mise run tf:bootstrap plan
   mise run tf:bootstrap apply
   ```

6. `terraform/bootstrap/backend_override.tf`を削除する

7. stateをR2 Bucketへ移行し、ローカルのstateを削除する

   ```sh
   mise run tf:bootstrap init -migrate-state
   rm -f terraform/bootstrap/terraform.tfstate terraform/bootstrap/terraform.tfstate.backup
   ```

8. 変更をコミットし、mainブランチにpushする。
   `.github/workflows/terraform-apply.yaml`のworkflowが`terraform/`をapplyする

9. `terraform/`のapplyが成功した後に、`.github/workflows/nix.yaml`のworkflowが成功していることを確認する。
   同じpushで実行したNixのworkflowは、`nix-cache`のsecretが登録される前にアップロードを実行した場合に失敗する。
   失敗した場合はNixのworkflowを再実行する

## bootstrapの再実行

`terraform/bootstrap/`は次の値を更新する場合にローカルからapplyする。

- CIのapply用のCloudflareのトークン
- GitHub Appの秘密鍵
- Nixの署名鍵

新しい値を[secretの暗号化](#secretの暗号化)の手順で暗号化してからapplyする。
暗号化したファイルの変更はplanの差分になる。
Nixの署名鍵を変更した場合は、`flake.nix`の`extra-trusted-public-keys`の公開鍵も変更する。

```sh
mise run tf:bootstrap plan
mise run tf:bootstrap apply
```
