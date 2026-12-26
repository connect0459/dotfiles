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
index=0
find "$target" -name '*.bats' -type f -print0 \
  | LC_ALL=C sort -z \
  | while IFS= read -r -d '' file; do
      index=$((index + 1))
      printf '%s/%05d\0%s\0' "$output_dir" "$index" "$file"
    done \
  | xargs -0 -n 2 -P "$jobs" bash -c "bats --print-output-on-failure \"\$2\" > \"\$1\" 2>&1" _ \
  || status=1

cat "$output_dir"/*
exit "$status"
