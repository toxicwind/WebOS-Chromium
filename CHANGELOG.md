# Changelog

## Unreleased (hammer-imugi)
- Added `source/container/resolve-canary.py` for dynamic Linux Chromium Canary resolution (162.0.8249.0).
- Added `source/container/check-patches-report.py` for full patch conflict matrices in a temporary git index.
- Hardened `source/tools/beta/mkbeta.sh` with `set -eu`, arg guard, and quoted `APP_TITLE`.
- Added `SOURCE_CHANNEL=canary` support in `source/config.env`, `source/container/setup-source.sh`, `ci/prep-cn.sh`, and `ci/package.sh`.
- Expanded `source/tools/lint.sh` to cover `ci/*.sh`, `ci/*.py`, and `source/patches/INDEX.md` sync.
- Added `CONTRIBUTING.md` for fork governance.
- Verified Bazel prep stamps (`preflight_amber.stamp`: OK, `240G` NVMe free, `amber_ready=http://127.0.0.1:25217`; `reconcile_gow.stamp`: OK for `161.0.8200.0`). Flagged mismatch: `vercheck` reports `162.0.8249.0` current (`162.0.8251.0` latest) while `BUILD.bazel`, `chrome/VERSION`, and `reconcile_gow.stamp` target `161.0.8200.0`; `:runtime_targets` (`phase2_161.stamp`) remains `manual` and unbuilt.
