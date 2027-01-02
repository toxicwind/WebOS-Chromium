#!/bin/bash
# tv-ui-hotpush.sh: zero-build live push for com.chipbreaker.haetae web UI files to LG TV.
# Skips Chromium compilation, Bazel, and IPK packaging entirely for HTML/CSS/JS iteration.
set -euo pipefail

TV_HOST="${TV_HOST:-10.0.0.176}"
REMOTE_APP="/media/developer/apps/usr/palm/applications/com.chipbreaker.haetae"

if [ "$#" -lt 1 ]; then
  echo "Usage: $0 <local-file> [more-files...]"
  echo "Example: $0 /home/toxic/pens/strawberrychips/product/gwanghwang/webos-ui/index.html"
  exit 1
fi

for f in "$@"; do
  [ -f "$f" ] || { echo "missing file: $f" >&2; exit 1; }
  name="$(basename "$f")"
  echo "[hotpush] $f -> root@$TV_HOST:$REMOTE_APP/$name"
  scp -q -o ConnectTimeout=5 -o BatchMode=yes "$f" "root@$TV_HOST:$REMOTE_APP/$name"
done

# Check live WAM inspector state (read-only)
ssh -o ConnectTimeout=5 -o BatchMode=yes "root@$TV_HOST" \
  "ls -lh $REMOTE_APP && curl -fsS --max-time 3 http://127.0.0.1:9998/json/version"
