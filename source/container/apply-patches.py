#!/usr/bin/env python3
"""apply-patches.py: apply patches/*.patch (in name order) to a Chromium checkout.

Supports both container execution (REPO/W/SNAP env vars, /opt/cn/patches) and
direct local execution (--repo, --patches-dir, --strip, --dry-run, --skip-failing, --report).
Keeps timestamps stable so ninja only rebuilds files whose contents actually changed.
"""
import argparse
import glob
import hashlib
import json
import os
import subprocess
import sys
import time


def sha(p):
    with open(p, "rb") as f:
        return hashlib.sha256(f.read()).hexdigest()


def parse_args():
    ap = argparse.ArgumentParser(description="Apply webos-chromium patches with drift reporting.")
    ap.add_argument("--repo", default=os.environ.get("REPO", ""), help="Path to Chromium src/ checkout")
    ap.add_argument("--work", default=os.environ.get("W", ""), help="Work directory (GIT_CEILING_DIRECTORIES)")
    ap.add_argument("--snap", default=os.environ.get("SNAP", ""), help="Snapshot directory for patch-state.json")
    ap.add_argument("--patches-dir", default="/opt/cn/patches", help="Directory containing *.patch files")
    ap.add_argument("-p", "--strip", type=int, default=1, help="Path strip level for git apply (use 2 when --repo is src/)")
    ap.add_argument("--dry-run", action="store_true", help="Check patches without modifying files")
    ap.add_argument("--skip-failing", action="store_true", help="Apply clean patches and report drifting ones instead of aborting")
    ap.add_argument("--report", default="", help="Optional JSON report output path")
    return ap.parse_args()


def main():
    a = parse_args()
    if not a.repo:
        sys.exit("missing --repo (or REPO env var)")
    work = a.work or os.path.dirname(os.path.abspath(a.repo))
    snap = a.snap or work
    patches = sorted(glob.glob(os.path.join(a.patches_dir, "*.patch")))
    if not patches:
        sys.exit(f"no patches found in {a.patches_dir}")

    env = dict(os.environ, GIT_CEILING_DIRECTORIES=work)
    def git_apply(*args, check=True):
        return subprocess.run(
            ["git", "apply", f"-p{a.strip}", *args],
            cwd=a.repo, env=env, check=check, capture_output=True, text=True,
        )

    state_in = os.path.join(snap, "patch-state.json")
    state_out = os.path.join(work, "patch-state.json")
    old = json.load(open(state_in)) if os.path.isfile(state_in) else {}

    applied, already, skipped, paths = [], [], [], []
    for p in patches:
        name = os.path.basename(p)
        chk = git_apply("--check", p, check=False)
        if chk.returncode != 0:
            rev = git_apply("--reverse", "--check", p, check=False)
            if rev.returncode == 0:
                already.append(name)
                continue
            err = (chk.stderr or "").strip().splitlines()
            msg = err[0] if err else "apply failed"
            if a.skip_failing or a.dry_run:
                skipped.append({"patch": name, "error": msg})
                print("skip", name, "-", msg)
                continue
            sys.exit(f"patch does not apply: {name}\n{chk.stderr}")

        if a.dry_run:
            applied.append(name)
            print("ok(dry)", name)
            continue

        ns = git_apply("--numstat", p, check=False)
        if ns.returncode == 0:
            for line in ns.stdout.splitlines():
                parts = line.split("\t", 2)
                if len(parts) == 3:
                    paths.append(parts[2])
        res = git_apply("--whitespace=nowarn", p, check=False)
        if res.returncode != 0:
            if a.skip_failing:
                err = (res.stderr or "").strip().splitlines()
                skipped.append({"patch": name, "error": err[0] if err else "apply failed"})
                print("skip", name)
                continue
            sys.exit(f"patch does not apply: {name}\n{res.stderr}")
        applied.append(name)
        print("applied", name)

    rebuilt = []
    if not a.dry_run:
        now = time.time()
        new = {}
        for rel in sorted(set(paths)):
            full = os.path.join(a.repo, rel)
            if not os.path.isfile(full):
                continue
            h = sha(full)
            prev = old.get(rel)
            if prev and prev["sha"] == h:
                os.utime(full, (prev["mtime"], prev["mtime"]))
                new[rel] = prev
            else:
                os.utime(full, (now, now))
                new[rel] = {"sha": h, "mtime": now}
                rebuilt.append(rel)
        with open(state_out, "w") as f:
            json.dump(new, f, indent=1, sort_keys=True)

    summary = {
        "total": len(patches),
        "applied": len(applied),
        "already_applied": len(already),
        "skipped": len(skipped),
        "dry_run": a.dry_run,
        "rebuilt_files": len(rebuilt),
        "skipped_list": skipped,
    }
    if a.report:
        os.makedirs(os.path.dirname(os.path.abspath(a.report)), exist_ok=True)
        with open(a.report, "w") as f:
            json.dump(summary, f, indent=2)
    print(f"SUMMARY total={summary['total']} applied={summary['applied']} already={summary['already_applied']} skipped={summary['skipped']} dry_run={summary['dry_run']}")


if __name__ == "__main__":
    main()
