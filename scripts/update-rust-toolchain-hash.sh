#!/usr/bin/env bash
set -eu
set -o pipefail

apply_state_dir="$(cd -- "$(dirname -- "$0")/../hm-modules/ardia/apply_state" && pwd)"
package_file="$apply_state_dir/package.nix"

channel="$(TOOLCHAIN_FILE="$apply_state_dir/rust-toolchain.toml" nix eval --raw --impure --expr \
  '(builtins.fromTOML (builtins.readFile (builtins.getEnv "TOOLCHAIN_FILE"))).toolchain.channel')"
hash="$(nix store prefetch-file --json "https://static.rust-lang.org/dist/channel-rust-$channel.toml" |
  jq --exit-status --raw-output '.hash')"

HASH="$hash" perl -0pi -e '
  s/(sha256 = ")[^"]*(";)/$1$ENV{HASH}$2/ or die "sha256 attribute not found in $ARGV\n"
' "$package_file"
