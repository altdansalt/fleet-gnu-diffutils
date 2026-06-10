#!/bin/sh
set -eu

if [ "$#" -lt 6 ]; then
  echo "usage: $0 DIFF CMP DIFF3 SDIFF INIT_SH TEST..." >&2
  exit 2
fi

diff_bin=$1
cmp_bin=$2
diff3_bin=$3
sdiff_bin=$4
init_sh=$5
shift 5

for var in diff_bin cmp_bin diff3_bin sdiff_bin init_sh; do
  eval "value=\$$var"
  case "$value" in
    /*) ;;
    *) value=$PWD/$value ;;
  esac
  eval "$var=\$value"
done

srcroot=${init_sh%/tests/init.sh}
if [ "$srcroot" = "$init_sh" ] || [ ! -f "$srcroot/tests/init.cfg" ]; then
  echo "could not determine upstream source root from init.sh anchor" >&2
  exit 2
fi

passed=0
skipped=0
failed=0

mkdir -p "$TEST_TMPDIR/home"

for test_script in "$@"; do
  case "$test_script" in
    /*) ;;
    *) test_script=$PWD/$test_script ;;
  esac

  workdir=$(mktemp -d "$TEST_TMPDIR/diffutils-test.XXXXXX")
  mkdir -p "$workdir/src"
  ln -s "$diff_bin" "$workdir/src/diff"
  ln -s "$cmp_bin" "$workdir/src/cmp"
  ln -s "$diff3_bin" "$workdir/src/diff3"
  ln -s "$sdiff_bin" "$workdir/src/sdiff"

  test_name=${test_script#"$srcroot/"}
  test_name=$(printf '%s\n' "$test_name" | sed 's,^\./,,;s,/,-,g')

  if (
    cd "$workdir/tests"
  ) 2>/dev/null; then
    :
  else
    mkdir -p "$workdir/tests"
  fi

  if (
    cd "$workdir/tests"
    env -i \
      PATH="$workdir/src:/usr/bin:/bin" \
      HOME="$TEST_TMPDIR/home" \
      TMPDIR="$TEST_TMPDIR" \
      SHELL=/bin/sh \
      PREFERABLY_POSIX_SHELL=/bin/sh \
      VERSION=3.12 \
      LC_ALL=C \
      LOCALE_FR=none \
      LOCALE_FR_UTF8=none \
      AWK=awk \
      GREP_OPTIONS= \
      abs_top_builddir="$workdir" \
      abs_top_srcdir="$srcroot" \
      abs_srcdir="$srcroot/tests" \
      built_programs="cmp diff diff3 sdiff" \
      srcdir="$srcroot/tests" \
      top_srcdir="$srcroot" \
      CC=cc \
      CONFIG_HEADER="$workdir/lib/config.h" \
      DIFFUTILS_TEST_NAME="$test_name" \
      MAKE=make \
      MALLOC_PERTURB_=87 \
      PACKAGE_BUGREPORT=bug-diffutils@gnu.org \
      PACKAGE_VERSION=3.12 \
      PERL= \
      REPLACE_GETCWD=0 \
      /bin/sh -c 'exec 9>&2; exec /bin/sh "$1"' sh "$test_script"
  ); then
    echo "PASS: $test_script"
    passed=$((passed + 1))
  else
    status=$?
    if [ "$status" -eq 77 ]; then
      echo "SKIP: $test_script"
      skipped=$((skipped + 1))
    else
      echo "FAIL: $test_script status=$status" >&2
      failed=$((failed + 1))
    fi
  fi
done

echo "TOTAL: $((passed + skipped + failed)) PASS: $passed SKIP: $skipped FAIL: $failed"
if [ "$passed" -eq 0 ]; then
  echo "every test skipped or failed: nothing verified is not a pass" >&2
  exit 1
fi
test "$failed" -eq 0
