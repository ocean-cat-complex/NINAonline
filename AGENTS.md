# Agent Guide - NINAonline macOS Sidecar

This repository is the NINA sidecar for the remote observatory workspace. When
working inside `/Users/apple-1/light_little_toys/Website of Remote Observatory`,
read the parent `AGENTS.md` first, then use this file for NINA-specific rules.

## Scope

- Upstream repository: `lijs24/NINAonline.git`.
- Runtime role: independent FastAPI sidecar for NINA device state, capture state, sequence state, image preview, event streaming, and optional local UI.
- Provider modes: `live` for NINA Advanced API, `sim` for local demo.
- Default service URL: `http://127.0.0.1:8788/`.
- Default NINA Advanced API URL: `http://127.0.0.1:1888`.
- Python: `>=3.9`; on this Mac use `/opt/homebrew/bin/python3.13` or an explicit arm64 venv.

Do not modify the Flask main site's dependencies or virtual environment to run
this sidecar.

## Python Environment

This Mac has an x86 Conda/Anaconda Python. Bare `python3` can resolve to
`/Users/apple-1/opt/anaconda3/bin/python3`; do not use it for development,
service startup, validation, or dependency installation. Use
`/opt/homebrew/bin/python3.13`, set `PYTHON=/opt/homebrew/bin/python3.13` for
the scripts, or use the sidecar venv created by those scripts. Do not use Conda,
Anaconda, or Python packages installed under `/Users/apple-1/opt/anaconda3/`.

## Read-Only Status Sync

For the remote observatory website, prefer read-only live mode:

```bash
./scripts/start-readonly.sh
```

This script sets:

```text
NINAWEB_PROVIDER=live
NINAWEB_READONLY=true
NINAWEB_HOST=127.0.0.1
NINAWEB_PORT=8788
NINAWEB_NINA_URL=http://127.0.0.1:1888
```

`NINAWEB_READONLY=true` is enforced in `backend/api/__init__.py` before device
connect/disconnect, camera/mount/focuser/filterwheel/guider/sequence/framing/aux
actions, and plate solving.
`NINAWEB_WRITABLE_DOMAINS` can selectively reopen domains while read-only mode
remains enabled. Use this only for intentional field testing, for example
`NINAWEB_WRITABLE_DOMAINS=camera` to allow camera parameters, capture, cooling,
preview, and plate solving while keeping mount/focuser/sequence and other
domains read-only.

## Files

```text
backend/app.py                 FastAPI app, websocket, static frontend routing
backend/api/__init__.py        /api/* route contract and readonly guard
backend/config.py              environment-driven settings
backend/gateway/base.py        gateway abstraction
backend/gateway/live.py        NINA Advanced API adapter
backend/gateway/sim/           simulator engine
frontend/nina-*.html           static UI pages
frontend/nina-theme.css        shared CSS from upstream SPA refresh
scripts/start-web.sh           normal sim/live service bootstrap
scripts/start-readonly.sh      live readonly status-sync bootstrap
scripts/doctor.sh              macOS validation entrypoint
scripts/smoke-readonly.py      standard-library read-only smoke test
```

Runtime/private files are ignored by git:

```text
.env
state/*.log
state/*.db
state/*.sqlite*
```

The launch scripts default to `NINAWEB_VENV=$HOME/.venvs/ninaonline-macos`
instead of creating a virtual environment inside this repository.

## Commands

Compile and repository hygiene check:

```bash
PYTHON=/opt/homebrew/bin/python3.13 ./scripts/doctor.sh
```

Run demo simulator:

```bash
./scripts/start-web.sh
```

Run against real NINA in read-only mode:

```bash
./scripts/start-readonly.sh
```

Smoke-check a running read-only service:

```bash
/opt/homebrew/bin/python3.13 scripts/smoke-readonly.py http://127.0.0.1:8788
```

Core read endpoints:

```text
GET /api/status
GET /api/devices
GET /api/equipment
GET /api/camera
GET /api/mount
GET /api/focuser
GET /api/filterwheel
GET /api/guider
GET /api/sequence
GET /api/camera/current-image
GET /api/camera/histogram
GET /api/events
WS  /api/socket
```

Current macOS branch includes the upstream SPA/camera refresh: aggregate
equipment loading, live camera control mapping, capture progress locking,
download/processing progress, client histogram plus MTF stretch, and new-image
timing fixes. Keep those features, but do not reintroduce Windows deployment
scripts or x86/Conda assumptions when syncing future `lijs24/NINAonline`
commits.

## Safety

- Keep the service bound to `127.0.0.1` unless LAN/tailnet exposure is intentional.
- Keep `NINAWEB_READONLY=true` for website status sync.
- Do not add non-macOS deployment launchers or service-manager content.
- Do not expose NINA Advanced API or this sidecar to the public internet without reverse-proxy authentication and network controls.
- If changing `backend/gateway/live.py`, validate against real NINA when available because the plugin response fields can vary by version.
