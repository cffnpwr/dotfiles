#!/usr/bin/env bash
set -eu
set -o pipefail

readonly repository='ardia-browser/plugins'

repository_root="$(git rev-parse --show-toplevel)"

fetch_hash() {
  nix store prefetch-file --json "$1" | jq --raw-output '.hash'
}

# cli-vで始まるタグを対象にする
tag="$(gh release list --repo "$repository" --exclude-pre-releases --json tagName \
  --jq '[.[].tagName | select(startswith("cli-v"))][0]')"
version=${tag#cli-v}

release_url="https://github.com/$repository/releases/download/$tag"
darwin_url="$release_url/ardia-cli-$version-macos-arm64.tar.gz"
linux_url="$release_url/ardia-cli-$version-linux-x64.tar.gz"

darwin_hash="$(fetch_hash "$darwin_url")"
linux_hash="$(fetch_hash "$linux_url")"

sources="$(jq --null-input \
  --arg version "$version" \
  --arg darwin_url "$darwin_url" \
  --arg darwin_hash "$darwin_hash" \
  --arg linux_url "$linux_url" \
  --arg linux_hash "$linux_hash" \
  '{
    version: $version,
    sources: {
      "aarch64-darwin": { url: $darwin_url, hash: $darwin_hash },
      "x86_64-linux": { url: $linux_url, hash: $linux_hash }
    }
  }')"

printf '%s\n' "$sources" >"$repository_root/pkgs/ardia-cli/sources.json"
