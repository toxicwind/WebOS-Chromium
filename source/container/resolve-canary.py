#!/usr/bin/env python3
"""resolve-canary.py: print the latest Linux Chromium Canary version and commit hash.

Set CANARY_CHROMIUM_COMMIT to pin a specific build for reproducible runs.

Usage:
  python3 source/container/resolve-canary.py
  python3 source/container/resolve-canary.py --json
"""
import argparse
import json
import os
import sys
import urllib.request

DASH_URL = (
    "https://chromiumdash.appspot.com/fetch_releases"
    "?channel=Canary&platform=Linux&num=1"
)


def main():
    ap = argparse.ArgumentParser(
        description="Resolve latest Linux Chromium Canary commit via Chromium Dash."
    )
    ap.add_argument(
        "--json", action="store_true", help="Print JSON instead of KEY=VALUE lines"
    )
    args = ap.parse_args()

    pinned = os.environ.get("CANARY_CHROMIUM_COMMIT", "").strip()
    if pinned:
        out = {
            "version": os.environ.get("CANARY_CHROMIUM_VERSION", "pinned"),
            "commit": pinned,
            "source": "env",
        }
    else:
        req = urllib.request.Request(
            DASH_URL, headers={"User-Agent": "webos-chromium-canary/1.0"}
        )
        with urllib.request.urlopen(req, timeout=20) as resp:
            row = json.loads(resp.read().decode("utf-8"))[0]
        out = {
            "version": row["version"],
            "commit": row["hashes"]["chromium"],
            "source": "chromiumdash",
        }

    if args.json:
        print(json.dumps(out))
    else:
        print(f"CANARY_VERSION={out['version']}")
        print(f"CANARY_COMMIT={out['commit']}")
    sys.exit(0)


if __name__ == "__main__":
    main()
