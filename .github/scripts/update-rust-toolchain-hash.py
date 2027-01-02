#!/usr/bin/env python3
"""Update the sha256 of package.nix from the channel in rust-toolchain.toml."""

from __future__ import annotations

import json
import re
import subprocess
import sys
import tomllib
from pathlib import Path
from typing import Any

REPO_ROOT = Path(__file__).resolve().parents[2]
APPLY_STATE_DIR = REPO_ROOT / "hm-modules/ardia/apply_state"
PACKAGE_FILE = APPLY_STATE_DIR / "package.nix"
TOOLCHAIN_FILE = APPLY_STATE_DIR / "rust-toolchain.toml"


def main() -> None:
  toolchain: object = tomllib.loads(TOOLCHAIN_FILE.read_text(encoding="utf-8"))
  table = toolchain.get("toolchain") if isinstance(toolchain, dict) else None
  channel = table.get("channel") if isinstance(table, dict) else None
  if not isinstance(channel, str) or not channel:
    sys.exit("failed to read toolchain.channel from rust-toolchain.toml")

  prefetch_proc = subprocess.run(
    ["nix", "store", "prefetch-file", "--json", f"https://static.rust-lang.org/dist/channel-rust-{channel}.toml"],
    check=True,
    capture_output=True,
    text=True,
  )
  prefetch: Any = json.loads(prefetch_proc.stdout)
  sha256 = prefetch.get("hash") if isinstance(prefetch, dict) else None
  if not isinstance(sha256, str) or not sha256:
    sys.exit("failed to get hash from nix store prefetch-file output")

  original = PACKAGE_FILE.read_text(encoding="utf-8")
  updated, count = re.subn(r'(sha256 = ")[^"]*(";)', lambda m: m.group(1) + sha256 + m.group(2), original, count=1)
  if count == 0:
    sys.exit(f"sha256 attribute not found in {PACKAGE_FILE}")
  if updated != original:
    PACKAGE_FILE.write_text(updated, encoding="utf-8")


if __name__ == "__main__":
  main()
