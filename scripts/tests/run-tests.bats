#!/usr/bin/env bats

setup() {
  RUN_TESTS_SH="$(cd "$BATS_TEST_DIRNAME/.." && pwd)/run-tests.sh"
  TMP="$(mktemp -d)"
}

teardown() {
  rm -rf "$TMP"
}

write_test_file() {
  local path="$1" name="$2" body="$3"
  mkdir -p "$(dirname "$path")"
  printf '@test "%s" {\n  %s\n}\n' "$name" "$body" > "$path"
}

@test "run-tests.sh runs every test file under the given directory, including nested ones" {
  write_test_file "$TMP/a.bats" "alpha" "true"
  write_test_file "$TMP/nested/b.bats" "bravo" "true"

  run "$RUN_TESTS_SH" "$TMP"

  [ "$status" -eq 0 ]
  [[ "$output" == *"ok 1 alpha"* ]]
  [[ "$output" == *"ok 1 bravo"* ]]
}

@test "run-tests.sh fails when any one test file fails, after running the others" {
  write_test_file "$TMP/a.bats" "alpha" "false"
  write_test_file "$TMP/b.bats" "bravo" "true"

  run "$RUN_TESTS_SH" "$TMP"

  [ "$status" -ne 0 ]
  [[ "$output" == *"not ok 1 alpha"* ]]
  [[ "$output" == *"ok 1 bravo"* ]]
}

@test "run-tests.sh reports every file even when paths differ only in separators and underscores" {
  write_test_file "$TMP/a/b_c.bats" "alpha" "true"
  write_test_file "$TMP/a_b/c.bats" "bravo" "true"

  run "$RUN_TESTS_SH" "$TMP"

  [ "$status" -eq 0 ]
  [[ "$output" == *"alpha"* ]]
  [[ "$output" == *"bravo"* ]]
}

@test "run-tests.sh runs test files concurrently" {
  write_test_file "$TMP/a.bats" "alpha" "touch '$TMP/a.started'; for i in \$(seq 100); do [ -e '$TMP/b.started' ] && return 0; sleep 0.1; done; false"
  write_test_file "$TMP/b.bats" "bravo" "touch '$TMP/b.started'; for i in \$(seq 100); do [ -e '$TMP/a.started' ] && return 0; sleep 0.1; done; false"

  TEST_JOBS=2 run "$RUN_TESTS_SH" "$TMP"

  [ "$status" -eq 0 ]
}

@test "run-tests.sh runs a single test file when given its path" {
  write_test_file "$TMP/a.bats" "alpha" "true"
  write_test_file "$TMP/b.bats" "bravo" "true"

  run "$RUN_TESTS_SH" "$TMP/a.bats"

  [ "$status" -eq 0 ]
  [[ "$output" == *"alpha"* ]]
  [[ "$output" != *"bravo"* ]]
}

@test "run-tests.sh fails when there are no test files to run" {
  run "$RUN_TESTS_SH" "$TMP"

  [ "$status" -ne 0 ]
  [[ "$output" == *"no test files"* ]]
}
