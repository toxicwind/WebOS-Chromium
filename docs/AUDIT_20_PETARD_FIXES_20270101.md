# WebOS-Chromium 161/162 + Haetae IPK: 20 Concrete Audit Fixes (2027-01-01)

Ground-truth audit after reading `phase2-161.sh`, `build-sysroot.sh`, `build-sysroot-compat.sh`,
`apply-patches.py`, `args.gn`, `config.env`, `mkipk.py`, `build-161.log`,
`build-162.log`, and live LG TV `10.0.0.176`.

## Root Petard: Unapplied Patch Stack
`phase2-161.sh` ran `gclient sync` + `gn gen` + `ninja` without ever running `apply-patches.py`.
All 78 patches in `source/patches/` were unapplied (`ALREADY_APPLIED=0`), including
`0041-glibc224-memfd-seals.patch` -- which directly caused the 8 undeclared identifier errors at
`[3960/64450]` even though `sysroot-tv/usr/include/linux/memfd.h` and `linux/fcntl.h` already exist.

## 20 Decisions & Actions (Ranked by Leverage)
1. **[DONE] Apply `0041-glibc224-memfd-seals.patch` to `161.0.8200.0` `src/`** and verify `obj/base/base/platform_shared_memory_region_posix.o` compiles cleanly.
2. **[DONE] Upgrade `source/container/apply-patches.py`** with `--repo`, `--patches-dir`, `-p/--strip`, `--dry-run`, `--skip-failing`, and `--report` (removing the hardcoded `/opt/cn/patches` container lock-in).
3. **Wire `apply-patches.py --skip-failing` into `phase2-161.sh`** before `gn gen` so `0001`, `0009`, `0012`, `0019`, `0031`, `0041`, and `0128` (45/78 clean patches) are always applied.
4. **Rebase the 33 drifting `159 -> 161` patches** (`0013`, `0015`, `0017`, `0024`, `0025`, `0027`, `0035`, `0049`, `0056`, `0060`, `0064`, `0072`, `0130`, etc.) starting with `0130-webos-link-time-optimisation.patch` before linking.
5. **Drop or gate the `cn_ndl_renderer.cc` dependent patches (`0039`, `0073`, `0077`)** until the base NDL patch is rebased for `161/162` (and stop enabling `enable_platform_ac3_eac3_audio = true` while `0073` is absent).
6. **Stop downloading `android-arm32.profdata` PGO profile** in `phase2-161.sh` when `chrome_pgo_phase = 0` (dead download waste).
7. **Fix `platform_shared_memory_region_posix.cc` upstream contradiction**: comment claims no glibc 2.27 requirement while omitting `<linux/memfd.h>` / `<linux/fcntl.h>` and relying on glibc 2.27 re-exports.
8. **Stop claiming `WebOS-Chromium 162` inside `com.chipbreaker.haetae` `2.2.0` `appinfo.json`** while WAM `:9998/json/version` runs stock `Chrome/68.0.3440.106`.
9. **Separate the two IPK targets explicitly**:
   - standalone browser: `io.github.sarahahzub.chromium` (`1.2.36` on TV)
   - embeddable runtime IPK: `com.chipbreaker.haetae` (`chrome` + `browser_shell` + `libcbe.so`).
10. **Extend `source/package/mkipk.py` with an `--embed-runtime` mode** that bundles `libcbe.so` and `browser_shell` alongside `chrome`, `chrome_crashpad_handler`, `libEGL.so`, and `libGLESv2.so`.
11. **Single source of truth for milestone version**: unify `BUILD.bazel`, `phase2-161.sh`, `config.env`, and `modalapp/build.py` (currently split across `159` comments, `161.0.8200.0` local checkout, `162.0.8249.0` pin, and `162.0.8251.0` available).
12. **Fix `sysroot-tv` glibc-2.24 vs jammy header shadowing audit** in `build-sysroot-compat.sh` so future Chromium bumps fail fast with a header preflight check instead of dying 2+ minutes into `//base`.
13. **Guard `use_tv_libwayland = true` behind patch `0019` verification** so `gn gen` fails loud if patch `0019` wasn't applied.
14. **Guard `cn_glibc_compat = true` behind patch `0031` + `0041` verification** in `gn-gen.sh` and `phase2-161.sh`.
15. **Add an early `arm-linux-gnueabihf` smoke compile for `memfd` + `fcntl` seals + `syscall(__NR_memfd_create)`** inside `preflight_amber` (`<1s` check instead of `133s` ninja failure).
16. **Run `apply-patches.py --report` locally via `nobazel-ninja.sh`** to keep drifting patches visible without cloud builder overhead.
17. **Removed `source/modalapp/`**: keep Chromium builds local via `nobazel-ninja.sh` + `ccache 30G`.
18. **Keep `is_official_build = true` / `thin_lto_enable_optimizations = true` disabled for the first bring-up build** until `0130-webos-link-time-optimisation.patch` is rebased cleanly (avoid multi-hour link OOM).
19. **Delete stale `159` references** in `source/args.gn`, `source/container/apply-patches.py`, and `source/container/build-builtins.sh` (`c159` symlink).
20. **Add a real TV smoke gate (`root` SSH + WAM `:9998/json/version` + settled screenshot)** asserting `Chrome/161` or `Chrome/162` (never `Chrome/68`) before marking any `haetae` runtime IPK shipped.
