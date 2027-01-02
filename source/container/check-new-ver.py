#!/usr/bin/env python3
"""check-new-ver.py: fast, non-blocking Chromium milestone check for daemon startup.

Probes Chromium Dash with a short timeout (default 3s), compares against the
current local/configured version, and never fails or blocks startup if offline.
Outputs JSON for easy wiring into neva-overlay.py (--version).
"""
import argparse
import json
import os
import re
import sys
import urllib.request

DASH_URL = (
    "https://chromiumdash.appspot.com/fetch_releases"
    "?channel=Canary&platform=Linux&num=1"
)


def parse_version_tuple(version):
    nums = [int(x) for x in re.findall(r"\d+", version or "")[:4]]
    return tuple(nums + [0] * (4 - len(nums)))


def read_current(override):
    if override:
        return override.strip()
    return os.environ.get("CANARY_CHROMIUM_VERSION", "").strip() or "0.0.0.0"


def fetch_latest(timeout_sec, mock_latest=None):
    if mock_latest:
        return {"version": mock_latest.strip(), "commit": "mock", "source": "mock"}
    req = urllib.request.Request(
        DASH_URL, headers={"User-Agent": "webos-chromium-vercheck/1.0"}
    )
    with urllib.request.urlopen(req, timeout=timeout_sec) as resp:
        row = json.loads(resp.read().decode("utf-8"))[0]
    return {
        "version": str(row.get("version", "")),
        "commit": str(row.get("hashes", {}).get("chromium", "")),
        "source": "chromiumdash",
    }


def main():
    ap = argparse.ArgumentParser(description="Non-blocking Chromium new-version check.")
    ap.add_argument("--current", help="Current version (defaults to CANARY_CHROMIUM_VERSION)")
    ap.add_argument("--timeout", type=float, default=3.0, help="HTTP timeout in seconds")
    ap.add_argument("--mock-latest", help="Mock latest version for offline testing")
    ap.add_argument("--offline", action="store_true", help="Skip network probe cleanly")
    args = ap.parse_args()

    current = read_current(args.current)
    cur_t = parse_version_tuple(current)

    if args.offline:
        print(json.dumps({
            "ok": True,
            "skipped": True,
            "reason": "offline-flag",
            "current": current,
            "current_milestone": cur_t[0],
            "update_available": False,
        }))
        return 0

    try:
        latest = fetch_latest(args.timeout, args.mock_latest)
        lat_ver = latest["version"]
        lat_t = parse_version_tuple(lat_ver)
        update = lat_t > cur_t
        out = {
            "ok": True,
            "skipped": False,
            "current": current,
            "current_milestone": cur_t[0],
            "latest": lat_ver,
            "latest_milestone": lat_t[0],
            "commit": latest["commit"],
            "source": latest["source"],
            "update_available": update,
        }
        if update:
            print(
                f"[vercheck] NEW milestone available: {lat_ver} (current: {current})",
                file=sys.stderr,
            )
        print(json.dumps(out))
        return 0
    except Exception as exc:
        print(
            f"[vercheck] skipped (non-blocking): {exc.__class__.__name__}: {exc}",
            file=sys.stderr,
        )
        print(json.dumps({
            "ok": False,
            "skipped": True,
            "reason": f"{exc.__class__.__name__}",
            "current": current,
            "current_milestone": cur_t[0],
            "update_available": False,
        }))
        return 0


if __name__ == "__main__":
    sys.exit(main())
