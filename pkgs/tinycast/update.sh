#!/usr/bin/env bash
set -eu
set -o pipefail

readonly repository='abue-ammar/tinycast'

repository_root="$(git rev-parse --show-toplevel)"

tag="$(gh release view --repo "$repository" --json tagName --jq '.tagName')"
version=${tag#v}

darwin_url="https://github.com/$repository/releases/download/$tag/Tinycast-$version.dmg"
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

printf '%s\n' "$sources" >"$repository_root/pkgs/tinycast/sources.json"
