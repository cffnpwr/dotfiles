locals {
  repository = "dotfiles"
}

# NOTE: CIのplanとapplyのjobのenvironment。SOPS_AGE_KEYだけを手動で登録
resource "github_repository_environment" "terraform" {
  repository  = local.repository
  environment = "terraform"
}

# NOTE: Nixのバイナリキャッシュにアップロードするjobのenvironment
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
resource "github_repository_environment" "update_bot" {
  repository  = local.repository
  environment = "update-bot"
}

locals {
  environments = {
    nix-cache  = github_repository_environment.nix_cache.environment
    update-bot = github_repository_environment.update_bot.environment
  }

  # NOTE: secret・variableのキーは<environment>/<名前>の形式

  # NOTE: Terraformが作成したリソースの値から作るsecret
  generated_secrets = {
    "nix-cache/AWS_ACCESS_KEY_ID" = cloudflare_account_token.nix_cache_upload.id
    # NOTE: R2のSecret Access KeyはAPIトークンの値をSHA-256でハッシュ化した値
    "nix-cache/AWS_SECRET_ACCESS_KEY" = sha256(cloudflare_account_token.nix_cache_upload.value)
  }

  # NOTE: Terraformの外で作成した値を登録するsecret
  external_secrets = merge([
    for environment, file in data.sops_file.environments : {
      for name, value in file.data : "${environment}/${name}" => value
    }
  ]...)

  # NOTE: GitHub AppのClient IDは秘密情報ではないため直接記載
  variables = {
    # NOTE: RenovateのPRに追加の更新をコミットするGitHub App
    "update-bot/UPDATE_BOT_APP_CLIENT_ID" = "Iv23lik6Pnc4eS9iNx1b"
  }
}

data "sops_file" "environments" {
  for_each = local.environments

  source_file = "${path.module}/secrets/environments/${each.key}.yaml"
}

resource "github_actions_environment_secret" "generated" {
  for_each = local.generated_secrets

  repository  = local.repository
  environment = local.environments[split("/", each.key)[0]]
  secret_name = split("/", each.key)[1]
  value       = each.value
}

resource "github_actions_environment_secret" "external" {
  for_each = nonsensitive(toset(keys(local.external_secrets)))

  repository  = local.repository
  environment = local.environments[split("/", each.key)[0]]
  secret_name = split("/", each.key)[1]
  value       = local.external_secrets[each.key]
}

resource "github_actions_environment_variable" "this" {
  for_each = local.variables

  repository    = local.repository
  environment   = local.environments[split("/", each.key)[0]]
  variable_name = split("/", each.key)[1]
  value         = each.value
}
