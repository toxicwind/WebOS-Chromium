# Contributing to WebOS-Chromium

All patches, scripts, and app code are BSD 3-Clause (`LICENSE` / `source/LICENSE`). No CLA or DCO is required.

## Compatibility baseline (do not break in PRs)
- Keep `SYSROOT_SOURCE=public`, `TV_GLIBC_MAX=2.24`, and `TV_LOADER=/lib/ld-linux.so.3` in `source/config.env`.
- Keep the webOS 3.4/4.x compat patches intact: `0031`, `0039`, `0041`, `0104`, `0106`, `0124`, `0126`.
- Never commit TV files or `rootfs.sqfs` dumps; sysroot stubs live as text in `source/container/tvabi/*.abi`.

## Patch rules (`source/patches/`)
- One change per file: `NNNN-short-name.patch` (paths start with `src/`).
- Add `# why:` lines before the diff and update `source/patches/INDEX.md`.
- Mark upstream edits with `chromium-native (patch NNNN):` and prefix logs with `cn-`.

## Checks to run before opening a PR
1. Lint (same as `.github/workflows/lint.yml`):
   `cd source && sh tools/lint.sh`
2. Patch series (stops at first failure):
   `sh source/container/check-patches.sh source/patches <neva-repo> <commit>`
3. Full conflict matrix (for milestone bumps / Canary 162):
   `python3 source/container/check-patches-report.py source/patches <neva-repo> <commit> --json /tmp/patch-report.json`
4. ABI check (after building):
   `TV_GLIBC_MAX=2.24 TV_LOADER=/lib/ld-linux.so.3 python3 source/container/check-abi.py <out-dir> <nss-lib-dir>`

## Workflows
- Edit `ci/gen-variant-workflow.py`, not the generated `.github/workflows/variant.yml`.
- Full IPK builds and `publish.yml` run manually on `main` only.
