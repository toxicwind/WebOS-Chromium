## Summary
- What changed and why?

## Checks
- [ ] `cd source && sh tools/lint.sh`
- [ ] `python3 source/container/check-patches-report.py source/patches <neva-repo> <commit>`
- [ ] Default compat invariants untouched (`SYSROOT_SOURCE=public`, `TV_GLIBC_MAX=2.24`, `TV_LOADER=/lib/ld-linux.so.3`)
