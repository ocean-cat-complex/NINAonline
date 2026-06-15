#!/usr/bin/env bash
# NINAonline macOS local service launcher.
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$DIR"

if [ -z "${PYTHON:-}" ]; then
  if [ -x /opt/homebrew/bin/python3.13 ]; then
    PYTHON=/opt/homebrew/bin/python3.13
  else
    PYTHON=python3
  fi
fi

VENV="${NINAWEB_VENV:-$HOME/.venvs/ninaonline-macos}"

if [ ! -x "$VENV/bin/python" ]; then
  echo "[install] creating $VENV with $PYTHON"
  "$PYTHON" -m venv "$VENV"
  "$VENV/bin/python" -m pip install --upgrade pip
  "$VENV/bin/python" -m pip install -r backend/requirements.txt
fi

export NINAWEB_PROVIDER="${NINAWEB_PROVIDER:-sim}"
export NINAWEB_READONLY="${NINAWEB_READONLY:-false}"
export NINAWEB_HOST="${NINAWEB_HOST:-127.0.0.1}"
export NINAWEB_PORT="${NINAWEB_PORT:-8788}"
export NINAWEB_NINA_URL="${NINAWEB_NINA_URL:-http://127.0.0.1:1888}"

echo "[start] provider=$NINAWEB_PROVIDER readonly=$NINAWEB_READONLY"
echo "        service=http://$NINAWEB_HOST:$NINAWEB_PORT/"
echo "        nina=$NINAWEB_NINA_URL"

cd backend
exec "$VENV/bin/python" run.py
