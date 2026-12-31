# Changelog

## Unreleased (hammer-imugi)
- Added `source/container/resolve-canary.py` for dynamic Linux Chromium Canary resolution (162.0.8249.0).
- Added `source/container/check-patches-report.py` for full patch conflict matrices in a temporary git index.
- Hardened `source/tools/beta/mkbeta.sh` with `set -eu`, arg guard, and quoted `APP_TITLE`.
- Added `SOURCE_CHANNEL=canary` support in `source/config.env`, `source/container/setup-source.sh`, `ci/prep-cn.sh`, and `ci/package.sh`.
- Expanded `source/tools/lint.sh` to cover `ci/*.sh`, `ci/*.py`, and `source/patches/INDEX.md` sync.
- Added `CONTRIBUTING.md` for fork governance.
