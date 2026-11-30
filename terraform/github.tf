locals {
  repository = "dotfiles"

  # NOTE: このrootが作成したリソースの値から作るsecret。キーは<environment>/<名前>の形式
  #       environmentの作成にはCIのapply用のGitHub Appに無いAdministrationの権限が必要なため、environmentはbootstrapのrootが作成
  generated_secrets = {
    "nix-cache/AWS_ACCESS_KEY_ID" = cloudflare_account_token.nix_cache_upload.id
    # NOTE: R2のSecret Access KeyはAPIトークンの値をSHA-256でハッシュ化した値
    "nix-cache/AWS_SECRET_ACCESS_KEY" = sha256(cloudflare_account_token.nix_cache_upload.value)
  }
}

resource "github_actions_environment_secret" "generated" {
  for_each = local.generated_secrets

  repository  = local.repository
  environment = split("/", each.key)[0]
  secret_name = split("/", each.key)[1]
  value       = each.value
}
