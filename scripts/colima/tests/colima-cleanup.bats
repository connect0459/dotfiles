#!/usr/bin/env bats

setup() {
  SCRIPT="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)/colima-cleanup.sh"
  FAKE_BIN="$BATS_TEST_DIRNAME/fixtures/default-profile-running"
  TMP="$(mktemp -d)"
  CALL_LOG="$TMP/colima-calls.log"
  : > "$CALL_LOG"
  export CALL_LOG
  unset SETUP_DRY_RUN
}

teardown() {
  rm -rf "$TMP"
}

@test "colima-cleanup.sh --help prints usage and exits 0" {
  run "$SCRIPT" --help
  [ "$status" -eq 0 ]
  [[ "$output" == *"Usage:"* ]]
}

@test "colima-cleanup.sh fails with a clear error when colima is not installed" {
  export PATH="/usr/bin:/bin"
  run "$SCRIPT"
  [ "$status" -eq 1 ]
  [[ "$output" == *"colima"* ]]
}

@test "colima-cleanup.sh fails when the target profile is not running" {
  export PATH="$FAKE_BIN:$PATH"
  run "$SCRIPT" --profile not-running
  [ "$status" -eq 1 ]
  [[ "$output" == *"not-running"* ]]
  ! grep -q "ssh" "$CALL_LOG"
}

@test "colima-cleanup.sh reports dry-run commands without invoking colima ssh" {
  export PATH="$FAKE_BIN:$PATH"
  export SETUP_DRY_RUN=1
  run "$SCRIPT"
  [ "$status" -eq 0 ]
  [[ "$output" == *"[DRY RUN] Would run: colima ssh --profile default -- docker system prune -a -f"* ]]
  [[ "$output" == *"[DRY RUN] Would run: colima ssh --profile default -- sudo fstrim -av"* ]]
  ! grep -q "ssh" "$CALL_LOG"
}

@test "colima-cleanup.sh dry-run honors a custom --profile" {
  export PATH="$FAKE_BIN:$PATH"
  export SETUP_DRY_RUN=1
  run "$SCRIPT" --profile work
  [ "$status" -eq 0 ]
  [[ "$output" == *"colima ssh --profile work -- docker system prune -a -f"* ]]
}

@test "colima-cleanup.sh runs prune then fstrim via colima ssh for a running profile" {
  export PATH="$FAKE_BIN:$PATH"
  run "$SCRIPT"
  [ "$status" -eq 0 ]
  grep -q -- "--profile default -- docker system prune -a -f" "$CALL_LOG"
  grep -q -- "--profile default -- sudo fstrim -av" "$CALL_LOG"
}

@test "colima-cleanup.sh fails and does not run fstrim when docker prune fails" {
  export PATH="$BATS_TEST_DIRNAME/fixtures/prune-fails:$PATH"

  run "$SCRIPT"
  [ "$status" -ne 0 ]
  ! grep -q "fstrim" "$CALL_LOG"
}

@test "colima-cleanup.sh exits with an error instead of hanging when --profile has no value" {
  run "$SCRIPT" --profile
  [ "$status" -eq 1 ]
  [[ "$output" == *"--profile"* ]]
}
