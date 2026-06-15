#!/usr/bin/env bash
# NINAonline read-only live status sync launcher for macOS.
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$DIR"

export NINAWEB_PROVIDER="${NINAWEB_PROVIDER:-live}"
export NINAWEB_READONLY="${NINAWEB_READONLY:-true}"
export NINAWEB_HOST="${NINAWEB_HOST:-127.0.0.1}"
export NINAWEB_PORT="${NINAWEB_PORT:-8788}"
export NINAWEB_NINA_URL="${NINAWEB_NINA_URL:-http://127.0.0.1:1888}"

exec ./scripts/start-web.sh
