#!/bin/sh
set -eu

runner=$1
init_sh=$2
test_script=$3

for var in runner init_sh test_script; do
  eval "value=\$$var"
  case "$value" in
    /*) ;;
    *) value=$PWD/$value ;;
  esac
  eval "$var=\$value"
done

if "$runner" /bin/true /bin/true /bin/true /bin/true "$init_sh" "$test_script"; then
  echo "suite unexpectedly passed with /bin/true" >&2
  exit 1
fi
