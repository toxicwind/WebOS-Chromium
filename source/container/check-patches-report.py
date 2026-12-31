#!/usr/bin/env python3
"""check-patches-report.py: test every *.patch in PATCH_DIR against COMMIT.

Unlike check-patches.sh (which stops at the first failure), this keeps testing the
rest of the series in a temporary git index so a milestone bump shows the full
conflict matrix in one pass.

Usage:
  python3 source/container/check-patches-report.py PATCH_DIR REPO COMMIT [--json OUT]
"""
import argparse
import json
import os
import subprocess
import sys
import tempfile


def run_git(repo, index_file, *args):
    env = dict(os.environ, GIT_INDEX_FILE=index_file)
    return subprocess.run(
        ["git", "-C", repo, "-c", "gc.auto=0", *args],
        env=env,
        capture_output=True,
        text=True,
    )


def main():
    ap = argparse.ArgumentParser(
        description="Check all *.patch files against a commit without stopping early."
    )
    ap.add_argument("patch_dir", help="Directory containing NNNN-*.patch files")
    ap.add_argument("repo", help="Path to Chromium/neva git repo")
    ap.add_argument("commit", help="Commit, tag, or branch to test against")
    ap.add_argument(
        "--json", dest="json_out", help="Optional path to write conflict report JSON"
    )
    args = ap.parse_args()

    patches = sorted(f for f in os.listdir(args.patch_dir) if f.endswith(".patch"))
    if not patches:
        sys.exit(f"no *.patch files in {args.patch_dir}")

    results = []
    with tempfile.NamedTemporaryFile(prefix="check-patches-", delete=False) as tf:
        idx = tf.name
    try:
        r = run_git(args.repo, idx, "read-tree", args.commit)
        if r.returncode != 0:
            sys.exit(f"read-tree failed: {r.stderr.strip()}")
        for name in patches:
            path = os.path.join(args.patch_dir, name)
            res = run_git(args.repo, idx, "apply", "--cached", path)
            ok = res.returncode == 0
            print(f"{'ok  ' if ok else 'FAIL'} {name}")
            if not ok:
                for line in res.stderr.strip().splitlines()[:4]:
                    print(f"     {line}")
            results.append({"patch": name, "ok": ok, "error": res.stderr.strip()})
    finally:
        if os.path.exists(idx):
            os.unlink(idx)

    failed = [x for x in results if not x["ok"]]
    print(f"\n{len(results) - len(failed)} ok, {len(failed)} failed of {len(results)}")
    if args.json_out:
        with open(args.json_out, "w", encoding="utf-8") as f:
            json.dump({"commit": args.commit, "results": results}, f, indent=2)
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
