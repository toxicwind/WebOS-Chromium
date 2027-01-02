# Bazel, Amber, and No-Build Status (2027-01-01)

## Truth About Bazel & Amber Here
- `BUILD.bazel` targets (`:preflight_amber`, `:reconcile_gow`, `:phase2_161_build`) are all `local = True` + `tags = ["local", "no-remote"]`. Bazel is a shell wrapper, not compiling or distributing C++ actions.
- Amber (`http://127.0.0.1:25217`) receives Build Event Stream invocation logs (`/invocation/...`), not remote C++ compilation or caching.
- Real engine: direct `ninja -C /mnt/nvme0n1/webos-chromium-build/src/out/tv -j 16 -k 1` with `ccache` raised from `5.0 GB` default to `30.0 GB` (`compression=true`, `depend_mode=true`).

## Prebuilt vs Must-Build
- Prebuilt standalone Chromium **`159.0.8154.0`** (`164.8 MB` `chrome`) already lives on TV `10.0.0.176` under `io.github.sarahahzub.chromium/browser/`.
- Missing everywhere: **`libcbe.so`** and **`browser_shell`** (only reason to run the 60k-target build for `com.chipbreaker.haetae`).

## Zero-Build & Fast Paths Added
- `source/container/nobazel-ninja.sh`: bypasses Bazel/Amber wrapper overhead, enforces `ccache -M 30G`, applies clean patches once (`patch-report-161.json`), decompresses `webos-arm.order.zst` (`45 MB`).
- `source/container/tv-ui-hotpush.sh`: zero-build direct push of `com.chipbreaker.haetae` HTML/CSS/JS files to `10.0.0.176` with WAM `:9998/json/version` check.
- `source/container/apply-patches.py`: local CLI (`--repo`, `--patches-dir`, `-p 2`, `--skip-failing`, `--report`).
- Active patch stack on `161.0.8200.0`: `49/78` applied (`48` new + `0041`), `29/78` skipped/drifting.
