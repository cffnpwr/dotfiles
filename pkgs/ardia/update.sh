#!/usr/bin/env bash
set -eu
set -o pipefail

readonly repository='ardia-browser/ardia'
readonly setting_schemas_path='crates/ardia-app/src/control_ops/setting_schemas.json'

repository_root="$(git rev-parse --show-toplevel)"

fetch_hash() {
  nix store prefetch-file --json "$1" | jq --raw-output '.hash'
}

# vで始まるタグを対象にする
tag="$(gh release list --repo "$repository" --exclude-pre-releases --json tagName \
  --jq '[.[].tagName | select(test("^v[0-9]"))][0]')"
version=${tag#v}

release_url="https://github.com/$repository/releases/download/$tag"
darwin_url="$release_url/Ardia-$version.dmg"
linux_url="$release_url/Ardia-$version-linux-x64.tar.xz"
setting_schemas_url="https://raw.githubusercontent.com/$repository/$tag/$setting_schemas_path"

darwin_hash="$(fetch_hash "$darwin_url")"
linux_hash="$(fetch_hash "$linux_url")"
setting_schemas_hash="$(fetch_hash "$setting_schemas_url")"

sources="$(jq --null-input \
  --arg version "$version" \
  --arg darwin_url "$darwin_url" \
  --arg darwin_hash "$darwin_hash" \
  --arg linux_url "$linux_url" \
  --arg linux_hash "$linux_hash" \
  --arg setting_schemas_url "$setting_schemas_url" \
  --arg setting_schemas_hash "$setting_schemas_hash" \
  '{
    version: $version,
    sources: {
      "aarch64-darwin": { url: $darwin_url, hash: $darwin_hash },
      "x86_64-linux": { url: $linux_url, hash: $linux_hash }
    },
    settingSchemas: { url: $setting_schemas_url, hash: $setting_schemas_hash }
  }')"

printf '%s\n' "$sources" >"$repository_root/pkgs/ardia/sources.json"
