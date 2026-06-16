#!/opt/homebrew/bin/python3.13
"""Smoke-check a running read-only NINAonline service."""
from __future__ import annotations

import json
import sys
import urllib.error
import urllib.request

BASE = (sys.argv[1] if len(sys.argv) > 1 else "http://127.0.0.1:8788").rstrip("/")


def get_json(path: str) -> dict:
    with urllib.request.urlopen(BASE + path, timeout=10) as response:
        return json.load(response)


def post_json(path: str, body: dict) -> tuple[int, dict]:
    data = json.dumps(body).encode("utf-8")
    request = urllib.request.Request(
        BASE + path,
        data=data,
        method="POST",
        headers={"Content-Type": "application/json"},
    )
    try:
        with urllib.request.urlopen(request, timeout=10) as response:
            return response.status, json.load(response)
    except urllib.error.HTTPError as exc:
        return exc.code, json.load(exc)


def check(name: str, passed: bool, detail: str = "") -> bool:
    status = "OK " if passed else "FAIL"
    suffix = f" - {detail}" if detail else ""
    print(f"  [{status}] {name}{suffix}")
    return passed


def main() -> int:
    print(f"read-only smoke test -> {BASE}")
    ok = True

    status = get_json("/api/status")
    ok &= check("status endpoint", bool(status.get("ok")), f"provider={status.get('provider')}")
    ok &= check("readonly enabled", status.get("readonly") is True)

    for path in ("/api/devices", "/api/camera", "/api/mount", "/api/sequence"):
        data = get_json(path)
        ok &= check(f"GET {path}", isinstance(data, dict))

    code, data = post_json(
        "/api/camera/action",
        {"action": "capture", "params": {"exposure": 1}, "session_id": "smoke"},
    )
    ok &= check("write guard", code == 423 and data.get("readonly") is True)

    print("result:", "ok" if ok else "failed")
    return 0 if ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
