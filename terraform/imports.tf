# NOTE: terraform/bootstrap/のstateとローカルから移行するリソース。移行のapplyの完了後にこのファイルを削除

import {
  to = cloudflare_r2_bucket.tfstate
  id = "${local.cloudflare_account_id}/dotfiles-tfstate/default"
}

import {
  to = github_repository_environment.terraform
  id = "dotfiles:terraform"
}

import {
  to = github_repository_environment.nix_cache
  id = "dotfiles:nix-cache"
}

import {
  to = github_repository_environment_deployment_policy.nix_cache_main
  id = "dotfiles:nix-cache:66882184"
}

import {
  to = github_repository_environment.update_bot
  id = "dotfiles:update-bot"
}
