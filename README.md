# GNU diffutils 3.12

## Targets

- `legacy_build` runs upstream `./configure --disable-nls && make` from the official GNU diffutils 3.12 release tarball.
- `legacy_binary` exposes the autotools-built `diff`; `legacy_cmp`, `legacy_diff3`, and `legacy_sdiff` expose the other upstream binaries.
- `legacy_test` runs the wired upstream `tests/` scripts against the legacy-built `diff`, `cmp`, `diff3`, and `sdiff`.
- `bazel_build` and `bazel_binary` build and expose native Bazel `diff`; `bazel_cmp`, `bazel_diff3`, and `bazel_sdiff` expose the other native binaries.
- `bazel_test` runs the same wired upstream `tests/` scripts against the native Bazel binaries.
- `parity_test` compares curated `diff` CLI cases byte-for-byte between the legacy and Bazel binaries.

## Build profile

The legacy profile is the upstream default configure profile with `--disable-nls`. NLS is disabled to keep gettext catalogs and translated diagnostics out of the parity surface; the command behavior and C-locale diagnostics exercised by the suite remain covered.

The native build mirrors the observed `make V=1` profile from that configure invocation. Generated `config.h`, gnulib replacement headers, `src/paths.h`, `src/version.c`, and `src/version.h` come from the same configure/make generation step. The native source lists match the observed `lib/libdiffutils.a`, `src/libver.a`, and the four program link inputs. Compile flags include upstream's default `-g -O2`, `-DHAVE_CONFIG_H`, `-DLOCALEDIR="/usr/local/share/locale"`, and warning suppressions. No Bazel `-c opt` transition is used.

## Upstream suite

GNU diffutils 3.12's program suite is the Automake `TESTS` list in `tests/Makefile.am`. `legacy_test` and `bazel_test` run the same `WIRED_TESTS` list of unchanged shell scripts through a driver that supplies Automake-style `srcdir`, `abs_top_srcdir`, `abs_top_builddir`, `built_programs`, and a `src/` directory containing all four binaries on `PATH`.

Wired coverage is 32 upstream shell tests. On this host both binaries report 30 passes, 2 upstream skips, and 0 failures. The runtime skips are upstream self-skips for `/proc/cmdline` size assumptions and missing valgrind. Exclusions are documented in `upstream_inventory_exclusions.txt`: support files and fixtures that match the inventory glob but are not Automake `TESTS` entries, plus `large-subopt`, which upstream marks as `XFAIL_TESTS`.

The driver preserves exit-77 skips, fails if any script fails, and rejects a zero-pass run. `suite_polarity_test` proves the driver fails when a real upstream test runs against `/bin/true`. `upstream_inventory_test` reconciles the wired list and exclusions against `@gnu_diffutils_src//:tests_tree`.

## Parity evidence

The strongest evidence is suite parity: the same 32 wired upstream `tests/` scripts run unchanged against the autotools-built binaries and the native Bazel binaries. `parity_test` adds byte-identical checks for unified diff output, quiet same-file comparison, whitespace ignoring, stdin input, `--version`, `--help`, and a missing-file error case. No output normalization is applied.

## Known gaps

This port models the Linux host profile produced by `./configure --disable-nls`. It does not model translated output, install artifacts, generated documentation, or the gnulib test subtree that full top-level `make check` also recurses into. The `large-subopt` upstream XFAIL is documented rather than reimplemented as Automake XFAIL semantics in the direct shell driver.
