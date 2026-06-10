# GNU diffutils fleet port

Upstream: GNU diffutils 3.12 from `https://ftp.gnu.org/gnu/diffutils/diffutils-3.12.tar.xz`.

Port run: Codex in the exe.dev VM on 2026-06-10. Initial scouting and implementation took roughly 2 hours of wall-clock time.

Capability path: paved autotools/C path using `@hello_build//tools:autotools.bzl%configure_make` for the legacy side, a generated configure-header action for the native side, upstream inventory reconciliation, unchanged upstream shell tests, polarity canary, and parity tests. No new generic hello_build wrapper was needed.

What broke:

- The release generates `config.h`, many gnulib replacement headers, `src/paths.h`, and `src/version.c`/`src/version.h` during configure/make. The native build has an explicit `generated_files` action that runs the same configure profile and copies those declared outputs.
- Gnulib has source-includes-source patterns, for example `xstrtoul.c` includes `xstrtol.c`. The native build makes the released `lib/**/*.c` files available as support inputs while compiling only the object list observed in `make V=1`.
- A top-level `make check TESTS=...` scout is not useful for selecting a subset because the `TESTS` override recurses into `gnulib-tests`. The port drives `tests/` scripts directly, matching the Automake `TESTS_ENVIRONMENT` variables they need.
- `large-subopt` is listed in upstream `XFAIL_TESTS`. The direct driver does not implement Automake XFAIL accounting, so that script is excluded with a written reason.

Review findings:

- The latest GNU diffutils release was verified from the GNU FTP index as 3.12, dated 2025-04-08, and the tarball SHA256 was verified locally as `7c8b7f9fc8609141fdea9cece85249d308624391ff61dedaf528fcb337727dfd`.
- The legacy side builds `src/diff`, `src/cmp`, `src/diff3`, and `src/sdiff` with `./configure --disable-nls && make`.
- The native side builds the same four programs from the observed `make V=1` source and archive inputs.
- Wired coverage is 32 upstream `tests/` scripts. Both `legacy_test` and `bazel_test` report `TOTAL: 32 PASS: 30 SKIP: 2 FAIL: 0`.
- `suite_polarity_test` runs `tests/help-version` against `/bin/true` for all four binaries and fails as required. The driver also fails a zero-pass run.

Residue:

- The native source list is transcribed from `make V=1` for GNU diffutils 3.12 and should be regenerated when the upstream version changes.
- The port does not model NLS, install outputs, generated documentation, the gnulib test subtree, or Automake XFAIL semantics for `large-subopt`.

## Review (Claude, 2026-06-10, adversarial pass)

- No defects found — sixth consecutive clean review. Verified hands-on:
  41 tests/ files reconcile (32 wired + 9 excluded); both sides identical
  (30 pass / 2 skips); the 2 skips are upstream-legitimate locale
  self-skips (diffutils' init.sh skips when a locale is unavailable
  instead of hard-requiring it, which is why this port needs no locale
  exclusions where sed/grep needed many); the single upstream XFAIL
  (large-subopt) is excluded with a verified reason; all four binaries
  (diff, cmp, diff3, sdiff) ship on both sides.
- Ran as one of two parallel codex ports (with xz) — no interference
  observed; the shared content-addressed disk cache handled concurrent
  writers fine.
