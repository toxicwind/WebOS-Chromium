#!/bin/bash
# build-amber.sh: default local/REAPI build path via beast (flux/amber on awrawr-pc).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SOURCE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
CFG="$SOURCE_DIR/config.env"

if [ -f "$CFG" ]; then
  while IFS='=' read -r k v; do
    k="${k%%#*}"; k="${k//[[:space:]]/}"
    v="${v%%#*}"; v="${v#"${v%%[![:space:]]*}"}"; v="${v%"${v##*[![:space:]]}"}"
    [ -n "$k" ] && [ -z "${!k+x}" ] && export "$k=$v"
  done < <(grep -E '^[A-Za-z_][A-Za-z0-9_]*=' "$CFG")
fi

BUILD_BACKEND="${BUILD_BACKEND:-beast}"
AMBER_URL="${AMBER_URL:-http://127.0.0.1:25217}"
AMBER_WORK_DIR="${AMBER_WORK_DIR:-/mnt/nvme0n1/webos-chromium-build}"
DRY_RUN=0
SRC_DIR=""

for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=1 ;;
    --src=*) SRC_DIR="${arg#--src=}" ;;
    -h|--help)
      echo "Usage: build-amber.sh [--dry-run] [--src=/path/to/chromium/src]"
      exit 0
      ;;
  esac
done

SRC_DIR="${SRC_DIR:-$AMBER_WORK_DIR/src}"

echo "[beast] backend=$BUILD_BACKEND work_dir=$AMBER_WORK_DIR dry_run=$DRY_RUN"
echo "[beast] host=$(hostname) cpus=$(nproc) avail_ram=$(free -h | awk 'NR==2{print $7}')"
df -h /mnt/nvme0n1 2>/dev/null | awk 'NR==2{print "[beast] nvme_free="$4" of "$2" ("$5" used)"}' || true

for tool in git python3 clang clang++ ninja docker; do
  if command -v "$tool" >/dev/null 2>&1; then
    echo "[beast] tool $tool=OK ($(command -v "$tool"))"
  else
    echo "[beast] tool $tool=MISSING"
  fi
done

if curl -fsS --max-time 3 "$AMBER_URL/readyz?server-type=amber-server" >/dev/null 2>&1; then
  echo "[beast] amber_ready=$AMBER_URL (OK)"
else
  echo "[beast] amber_ready=$AMBER_URL (unreachable, continuing local-only)"
fi

echo "[beast] running non-blocking new-version check"
VER_JSON="$(python3 "$SCRIPT_DIR/check-new-ver.py" --current "${CANARY_CHROMIUM_VERSION:-162.0.8249.0}" --timeout 3 || true)"
echo "[beast] vercheck=$VER_JSON"

if [ -d "$SRC_DIR" ]; then
  if [ "$DRY_RUN" -eq 1 ]; then
    python3 "$SCRIPT_DIR/neva-overlay.py" "$SRC_DIR" --dry-run
  else
    python3 "$SCRIPT_DIR/neva-overlay.py" "$SRC_DIR"
  fi
else
  echo "[beast] src_dir not present yet: $SRC_DIR (ready for sync; neva-overlay.py will run feature-first once checked out)"
fi

echo "[beast] preflight complete"
