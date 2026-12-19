#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_root"

wheel_dir="dist/wheels"
rm -rf "$wheel_dir"
mkdir -p "$wheel_dir"
uv build --wheel --out-dir "$wheel_dir"
