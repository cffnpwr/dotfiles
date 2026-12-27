#!/usr/bin/env bash
set -eu
set -o pipefail

readonly release_url='https://getnotchnook.com/pro-updates/v2'

repository_root="$(git rev-parse --show-toplevel)"

releases="$(curl --fail --silent --show-error --location "$release_url/appcast.xml" |
  yq --input-format xml --output-format json '.rss.channel.item' |
  jq '[.] | flatten')"

# ビルド番号が最大のitemを最新のリリースとして選択
release="$(jq 'max_by(.["sparkle:version"] | tonumber)' <<<"$releases")"
version="$(jq --raw-output '.["sparkle:shortVersionString"]' <<<"$release")"
build="$(jq --raw-output '.["sparkle:version"]' <<<"$release")"

darwin_url="$release_url/NotchNook-Pro-build$build.dmg"
darwin_hash="$(nix store prefetch-file --json "$darwin_url" | jq --raw-output '.hash')"

sources="$(jq --null-input \
  --arg version "$version" \
  --arg darwin_url "$darwin_url" \
  --arg darwin_hash "$darwin_hash" \
  '{
    version: $version,
    sources: {
      "aarch64-darwin": { url: $darwin_url, hash: $darwin_hash }
    }
  }')"

printf '%s\n' "$sources" >"$repository_root/pkgs/notchnook-pro/sources.json"
