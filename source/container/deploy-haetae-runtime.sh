#!/bin/bash
# deploy-haetae-runtime.sh: guarded deploy + TV smoke gate for com.chipbreaker.haetae runtime.
# Dry-run by default; refuses to touch 10.0.0.176 unless chrome + browser_shell + libcbe.so exist.
set -euo pipefail

TV_HOST="${TV_HOST:-10.0.0.176}"
OUT_DIR="${OUT_DIR:-/mnt/nvme0n1/webos-chromium-build/src/out/tv}"
REMOTE_APP="/media/developer/apps/usr/palm/applications/com.chipbreaker.haetae"
EXPECTED_MAJOR="${EXPECTED_MAJOR:-162}"
APPLY=0

for arg in "$@"; do
  case "$arg" in
    --apply) APPLY=1 ;;
    --out=*) OUT_DIR="${arg#--out=}" ;;
    --expect=*) EXPECTED_MAJOR="${arg#--expect=}" ;;
    -h|--help)
      echo "Usage: $0 [--out=DIR] [--expect=161|162] [--apply]"
      exit 0
      ;;
  esac
done

echo "[deploy-gate] out_dir=$OUT_DIR expect=Chrome/$EXPECTED_MAJOR apply=$APPLY tv=$TV_HOST"
MISSING=0
for bin in chrome browser_shell libcbe.so; do
  if [ -f "$OUT_DIR/$bin" ]; then
    echo "[deploy-gate] OK $bin ($(du -h "$OUT_DIR/$bin" | cut -f1))"
    file "$OUT_DIR/$bin" 2>/dev/null || true
  else
    echo "[deploy-gate] MISSING $OUT_DIR/$bin" >&2
    MISSING=1
  fi
done

if [ "$MISSING" -ne 0 ]; then
  echo "[deploy-gate] REFUSED: build incomplete (missing required runtime artifacts). TV untouched." >&2
  exit 2
fi

if [ "$APPLY" -ne 1 ]; then
  echo "[deploy-gate] DRY-RUN passed artifact check. Re-run with --apply to stage and smoke-check on $TV_HOST."
  exit 0
fi

# Back up current remote app metadata + files before copying runtime
TS="$(date -u +%Y%m%dT%H%M%SZ)"
ssh -o ConnectTimeout=5 -o BatchMode=yes "root@$TV_HOST" "
  mkdir -p $REMOTE_APP/browser /tmp/haetae-backup-$TS &&
  cp -a $REMOTE_APP/appinfo.json $REMOTE_APP/index.html /tmp/haetae-backup-$TS/ 2>/dev/null || true
"
for bin in chrome browser_shell libcbe.so; do
  scp -o ConnectTimeout=10 -o BatchMode=yes "$OUT_DIR/$bin" "root@$TV_HOST:$REMOTE_APP/browser/$bin"
done

# Smoke gate: check WAM /json/version reports expected Chrome major (never Chrome/68)
UA_JSON="$(ssh -o ConnectTimeout=5 -o BatchMode=yes "root@$TV_HOST" "curl -fsS --max-time 3 http://127.0.0.1:9998/json/version")"
echo "[deploy-gate] TV :9998/json/version => $UA_JSON"
if ! echo "$UA_JSON" | grep -q "Chrome/$EXPECTED_MAJOR"; then
  echo "[deploy-gate] SMOKE FAIL: TV did not report Chrome/$EXPECTED_MAJOR (backup at /tmp/haetae-backup-$TS)" >&2
  exit 3
fi
echo "[deploy-gate] SMOKE PASS: Chrome/$EXPECTED_MAJOR live on $TV_HOST"
