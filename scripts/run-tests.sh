#!/usr/bin/env bash

target="${1:-scripts}"
jobs="${TEST_JOBS:-$(getconf _NPROCESSORS_ONLN)}"

if [ -z "$(find "$target" -name '*.bats' -type f)" ]; then
  echo "no test files found under $target" >&2
  exit 1
fi

output_dir="$(mktemp -d)"
trap 'rm -rf "$output_dir"' EXIT

status=0
# shellcheck disable=SC2016
find "$target" -name '*.bats' -type f -print0 \
  | OUTPUT_DIR="$output_dir" xargs -0 -n 1 -P "$jobs" bash -c \
    'bats --print-output-on-failure "$1" > "$OUTPUT_DIR/$(printf "%s" "$1" | tr / _)" 2>&1' _ \
  || status=1

cat "$output_dir"/*
exit "$status"
