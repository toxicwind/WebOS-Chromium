#!/bin/sh
# mkbeta.sh BROWSER_TAR VERSION LAUNCHER OUTDIR [REQUIRES] [LIBDIR]: Chromium Beta IPK (app id org.nativechromium.browser.beta,
# badge icons) from this checkout's package/. LIBDIR holds the NSS and NSPR libraries (container/nss/ship-list.txt); it is
# shipped as <app>/lib. Installs next to the normal Chromium. Runs on the build host.
set -eu
[ $# -ge 4 ] || { echo "usage: $0 BROWSER_TAR VERSION LAUNCHER OUTDIR [REQUIRES] [LIBDIR]" >&2; exit 2; }
H=$(cd "$(dirname "$0")/../.." && pwd); B=$(mktemp -d); trap 'rm -rf $B' EXIT
LIBDIR=
if [ -n "$6" ]; then LIBDIR=$(cd "$6" && pwd); fi
cp -r "$H/package" "$B/package"; rm -rf "$B/package/__pycache__"
mkdir -p "$B/container/nss"; cp "$H/container/nss/ship-list.txt" "$B/container/nss/"
# BETA_APP_ID, BETA_TITLE and BETA_BADGE make a separate app for one group of testers.
AID=${BETA_APP_ID:-org.nativechromium.browser.beta}; ATI=${BETA_TITLE:-Chromium Beta}
python3 - "$H/config.env" "$B/config.env" "$AID" "$ATI" <<'PY'
import sys
src, dst, aid, ati = sys.argv[1:]
lines = open(src, encoding="utf-8").read().splitlines()
out = []
for line in lines:
    if line.startswith("APP_ID="):
        out.append(f"APP_ID={aid}")
    elif line.startswith("APP_TITLE="):
        out.append(f'APP_TITLE="{ati}"')
    else:
        out.append(line)
open(dst, "w", encoding="utf-8").write("\n".join(out) + "\n")
PY
cd "$B/package"
python3 "$H/tools/beta/badge.py" icon.png icon.png "${BETA_BADGE:-}"; python3 "$H/tools/beta/badge.py" largeIcon.png largeIcon.png "${BETA_BADGE:-}"
python3 "$H/tools/beta/splash.py" splash.png splash.png
python3 mkipk.py --browser "$1" --version "$2" --launcher "$3" --out "$4" ${5:+--requires "$5"} ${LIBDIR:+--lib-dir "$LIBDIR"}
