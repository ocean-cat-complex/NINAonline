#!/usr/bin/env bash
# macOS validation entrypoint for NINAonline.
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$DIR"

if [ -z "${PYTHON:-}" ]; then
  if [ -x /opt/homebrew/bin/python3.13 ]; then
    PYTHON=/opt/homebrew/bin/python3.13
  else
    echo "[doctor] /opt/homebrew/bin/python3.13 not found; set PYTHON to an arm64 Python explicitly" >&2
    exit 1
  fi
fi

echo "[doctor] python: $("$PYTHON" --version)"
cleanup() {
  find backend scripts -name __pycache__ -type d -prune -exec rm -rf {} +
}
trap cleanup EXIT

PYTHONDONTWRITEBYTECODE=1 "$PYTHON" -B -m compileall -q backend scripts
cleanup

if find . -path ./.git -prune -o -path ./.venv -prune -o \( -name '*.[b]at' -o -name '*.[c]md' -o -name '*.[p]s1' \) -print | grep -q .; then
  echo "[doctor] unsupported platform deployment files found" >&2
  find . -path ./.git -prune -o -path ./.venv -prune -o \( -name '*.[b]at' -o -name '*.[c]md' -o -name '*.[p]s1' \) -print >&2
  exit 1
fi

git diff --check
echo "[doctor] ok"
