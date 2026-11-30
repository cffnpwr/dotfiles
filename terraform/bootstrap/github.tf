locals {
  repository = "dotfiles"
}

resource "github_repository_environment" "terraform_plan" {
  repository  = local.repository
  environment = "terraform-plan"
}

resource "github_repository_environment" "terraform_apply" {
  repository  = local.repository
  environment = "terraform-apply"

  # NOTE: シークレットを読めるブランチをmainブランチに限定
  deployment_branch_policy {
    protected_branches     = false
    custom_branch_policies = true
  }
}

resource "github_repository_environment_deployment_policy" "terraform_apply_main" {
  repository     = github_repository_environment.terraform_apply.repository
  environment    = github_repository_environment.terraform_apply.environment
  branch_pattern = "main"
}

# NOTE: Nixのバイナリキャッシュにアップロードするjobのenvironment
#       R2の認証情報は、アップロード用のトークンを作成するmainのrootが登録
resource "github_repository_environment" "nix_cache" {
  repository  = local.repository
  environment = "nix-cache"

  # NOTE: シークレットを読めるブランチをmainブランチに限定
  deployment_branch_policy {
    protected_branches     = false
    custom_branch_policies = true
  }
}

resource "github_repository_environment_deployment_policy" "nix_cache_main" {
  repository     = github_repository_environment.nix_cache.repository
  environment    = github_repository_environment.nix_cache.environment
  branch_pattern = "main"
}

# NOTE: pull_requestではブランチの条件と照合するGITHUB_REFがPRのブランチ名にならないため、限定しない
resource "github_repository_environment" "flake_lock" {
  repository  = local.repository
  environment = "flake-lock"
}

locals {
  environments = {
    terraform-plan  = github_repository_environment.terraform_plan.environment
    terraform-apply = github_repository_environment.terraform_apply.environment
    nix-cache       = github_repository_environment.nix_cache.environment
    flake-lock      = github_repository_environment.flake_lock.environment
  }

  # NOTE: secret・variableのキーは<environment>/<名前>の形式

  # NOTE: このrootが作成したリソースの値から作るsecret
  #       元のリソースがstateに平文を保存するため、平文のvalueで登録
  generated_secrets = {
    # NOTE: applyのS3 backendの認証情報はworkflowがCLOUDFLARE_API_TOKENから作成
    "terraform-plan/AWS_ACCESS_KEY_ID" = cloudflare_account_token.terraform_plan.id
    # NOTE: R2のSecret Access KeyはAPIトークンの値をSHA-256でハッシュ化した値
    "terraform-plan/AWS_SECRET_ACCESS_KEY" = sha256(cloudflare_account_token.terraform_plan.value)
    "terraform-plan/CLOUDFLARE_API_TOKEN"  = cloudflare_account_token.terraform_plan.value
  }

  # NOTE: Terraformの外で作成した値を登録するenvironmentのsecret
  #       stateに平文を保存しないため、environmentの公開鍵で暗号化した値をsecrets/environments/<キー>.jsonから読む
  #       ファイルはmise run tf:bootstrap:seal-secretで作成
  encrypted_secrets = toset([
    "terraform-plan/PLAN_APP_PRIVATE_KEY",
    # NOTE: APIトークンで作成したトークンにはAccount API Tokens Writeを付けられないため、ダッシュボードで作成したトークンを登録
    "terraform-apply/CLOUDFLARE_API_TOKEN",
    "terraform-apply/APPLY_APP_PRIVATE_KEY",
    "flake-lock/FLAKE_LOCK_APP_PRIVATE_KEY",
    "nix-cache/NIX_SIGNING_KEY",
  ])

  # NOTE: Terraformの外で作成した値を登録するrepository secret。キーはsecretの名前
  #       リポジトリの公開鍵で暗号化した値をsecrets/repository/<キー>.jsonから読む
  repository_encrypted_secrets = toset([])

  # NOTE: GitHub AppのClient IDは秘密情報ではないため直接記載
  variables = {
    "terraform-plan/PLAN_APP_CLIENT_ID"   = "Iv23lieZb7yJWzW2BE9l"
    "terraform-apply/APPLY_APP_CLIENT_ID" = "Iv23lil7pWPOjOG4wWZf"
    # NOTE: RenovateのPRにflake.lockの更新をコミットするGitHub App
    "flake-lock/FLAKE_LOCK_APP_CLIENT_ID" = "Iv23lik6Pnc4eS9iNx1b"
  }
}

resource "github_actions_environment_secret" "generated" {
  for_each = local.generated_secrets

  repository  = local.repository
  environment = local.environments[split("/", each.key)[0]]
  secret_name = split("/", each.key)[1]
  value       = each.value
}

resource "github_actions_environment_secret" "encrypted" {
  for_each = local.encrypted_secrets

  repository      = local.repository
  environment     = local.environments[split("/", each.key)[0]]
  secret_name     = split("/", each.key)[1]
  key_id          = jsondecode(file("${path.module}/secrets/environments/${each.key}.json")).key_id
  value_encrypted = jsondecode(file("${path.module}/secrets/environments/${each.key}.json")).value_encrypted
}

resource "github_actions_secret" "encrypted" {
  for_each = local.repository_encrypted_secrets

  repository      = local.repository
  secret_name     = each.key
  key_id          = jsondecode(file("${path.module}/secrets/repository/${each.key}.json")).key_id
  value_encrypted = jsondecode(file("${path.module}/secrets/repository/${each.key}.json")).value_encrypted
}

resource "github_actions_environment_variable" "this" {
  for_each = local.variables

  repository    = local.repository
  environment   = local.environments[split("/", each.key)[0]]
  variable_name = split("/", each.key)[1]
  value         = each.value
}
