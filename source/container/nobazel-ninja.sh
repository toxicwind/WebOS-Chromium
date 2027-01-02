#!/bin/bash
# nobazel-ninja.sh: direct ninja + ccache (30G) runner bypassing Bazel/Amber wrapper overhead.
# Zero-build fast path for iterating on webos-chromium C++ targets without Bazel graph startup.
set -euo pipefail

WORK="${WORK:-/mnt/nvme0n1/webos-chromium-build}"
REPO_DIR="${REPO_DIR:-/home/toxic/pens/strawberrychips/product/webos-chromium}"
SRC="$WORK/src"
OUT="$SRC/out/tv"
LOG="${LOG:-$WORK/build-161-resume.log}"
TARGETS="${*:-chrome browser_shell libcbe.so}"

export CCACHE_DIR="$WORK/ccache"
export CCACHE_BASEDIR="$SRC"
export CCACHE_NOHASHDIR=1
export CCACHE_COMPILERCHECK=content
export CCACHE_SLOPPINESS=include_file_ctime,include_file_mtime,time_macros,file_macro,pch_defines
export CCACHE_MAXSIZE=30G
export CCACHE_COMPRESS=1
export CCACHE_DEPEND=1
export PATH="/usr/local/bin:/usr/bin:$PATH:$WORK/depot_tools"

mkdir -p "$CCACHE_DIR"
ccache -M 30G >/dev/null 2>&1 || true
ccache -o compression=true >/dev/null 2>&1 || true
ccache -o depend_mode=true >/dev/null 2>&1 || true

# Apply clean patches only if no report exists yet
if [ ! -f "$WORK/patch-report-161.json" ] && [ -f "$REPO_DIR/source/container/apply-patches.py" ]; then
  echo "[nobazel] running apply-patches.py --skip-failing..."
  python3 "$REPO_DIR/source/container/apply-patches.py" \
    --repo "$SRC" --work "$WORK" --patches-dir "$REPO_DIR/source/patches" \
    -p 2 --skip-failing --report "$WORK/patch-report-161.json"
fi

# Decompress real orderfile if missing or empty
if [ ! -s "$SRC/chrome/build/webos-arm.order" ] && [ -f "$REPO_DIR/source/orderfile/webos-arm.order.zst" ]; then
  echo "[nobazel] decompressing webos-arm.order.zst..."
  zstd -dc "$REPO_DIR/source/orderfile/webos-arm.order.zst" > "$SRC/chrome/build/webos-arm.order.tmp"
  mv "$SRC/chrome/build/webos-arm.order.tmp" "$SRC/chrome/build/webos-arm.order"
fi

echo "[nobazel] launching: ninja -C $OUT -j $(nproc) -k 1 $TARGETS"
ninja -C "$OUT" -j "$(nproc)" -k 1 $TARGETS 2>&1 | tee -a "$LOG"
ccache -s | grep -E "Cacheable|Hits:|Misses:|Cache size" || true
