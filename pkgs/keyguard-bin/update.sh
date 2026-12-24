#!/usr/bin/env bash
set -eu
set -o pipefail

readonly repository='AChep/keyguard-app'

repository_root="$(git rev-parse --show-toplevel)"

release="$(gh release view --repo "$repository" --json tagName,assets)"
tag="$(jq --raw-output '.tagName' <<<"$release")"
# タグは日付のため、バージョンをアセットの名前から取得
version="$(jq --raw-output \
  '.assets[].name | capture("^Keyguard-(?<version>[0-9.]+)-apple\\.dmg$").version' <<<"$release")"

darwin_url="https://github.com/$repository/releases/download/$tag/Keyguard-$version-apple.dmg"
darwin_hash="$(nix store prefetch-file --json "$darwin_url" | jq --raw-output '.hash')"

sources="$(jq --null-input \
  --arg version "$version" \
  --arg tag "$tag" \
  --arg darwin_url "$darwin_url" \
  --arg darwin_hash "$darwin_hash" \
  '{
    version: $version,
    tag: $tag,
    sources: {
      "aarch64-darwin": { url: $darwin_url, hash: $darwin_hash }
    }
  }')"

printf '%s\n' "$sources" >"$repository_root/pkgs/keyguard-bin/sources.json"
