#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_root"

target="${1:-testpypi}"
case "$target" in
  testpypi) publish_url="https://test.pypi.org/legacy/" ;;
  pypi) publish_url="https://upload.pypi.org/legacy/" ;;
  *)
    echo "Usage: $0 [testpypi|pypi]" >&2
    exit 2
    ;;
esac

if [[ -z "${UV_PUBLISH_TOKEN:-}" ]]; then
  echo "Set UV_PUBLISH_TOKEN to a token for the selected repository." >&2
  exit 2
fi

"$repo_root/scripts/build-wheel.sh"
uv publish --publish-url "$publish_url" dist/wheels/*.whl
