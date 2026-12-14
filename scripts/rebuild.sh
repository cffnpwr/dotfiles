#!/usr/bin/env bash
set -eu
set -o pipefail

readonly subcommands=('build' 'switch')

if [ "$#" -lt 1 ] || [ "$#" -gt 2 ] || ! grep -Fqx -- "$1" < <(printf '%s\n' "${subcommands[@]}"); then
  printf '%s\n' "usage: rebuild.sh <build|switch> [host]" >&2
  exit 1
fi
action=$1
host=${2:-}

dotfiles_dir="$(cd -- "$(dirname -- "$0")/.." && pwd)"

if [ "$(id -u)" -ne 0 ] && [ "$action" = switch ]; then
  identity="${XDG_CONFIG_HOME:-$HOME/.config}/age/key.txt"

  # age鍵が無い場合だけ、パスフレーズを入力して復号
  if [ ! -f "$identity" ]; then
    mkdir -p "$(dirname -- "$identity")"
    nix shell --inputs-from "$dotfiles_dir" nixpkgs#age --command \
      age --decrypt --output "$identity" "$dotfiles_dir/modules/core/secrets/identity.age"
    chmod 600 "$identity"
  fi
fi

# `rebuild.sh switch`はroot権限で実行
# trusted-usersに含まれないユーザーはflake.nixのsubstituterを使えないためroot権限で実行
if [ "$(id -u)" -ne 0 ] &&
  { [ "$action" = switch ] || ! grep -Fq '"trusted":true' < <(nix store info --json); }; then
  exec sudo -H env "PATH=$PATH" "NIX_CONFIG=${NIX_CONFIG:-}" "$0" "$@"
fi

# flake.nixのnixConfigを確認なしで使用
export NIX_CONFIG="${NIX_CONFIG:-}
accept-flake-config = true"

os="$(uname -s)"
case "$os" in
Darwin)
  host=${host:-"$(scutil --get LocalHostName)"}
  darwin_rebuild="$(nix build --no-link --print-out-paths \
    "$dotfiles_dir#darwinConfigurations.$host.config.system.build.darwin-rebuild")"
  rebuild=("$darwin_rebuild/bin/darwin-rebuild")
  ;;
Linux)
  host=${host:-"$(uname -n)"}
  if grep -Eq '^ID="?nixos"?$' /etc/os-release; then
    rebuild=(nixos-rebuild)
  else
    rebuild=(nix run --inputs-from "$dotfiles_dir" system-manager --)
  fi
  ;;
*)
  printf 'unsupported OS: %s (supported: Darwin, Linux)\n' "$os" >&2
  exit 1
  ;;
esac

"${rebuild[@]}" "$action" --flake "$dotfiles_dir#$host"
