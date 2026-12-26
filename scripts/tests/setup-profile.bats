#!/usr/bin/env bats

setup() {
  SCRIPTS_DIR="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"
  REPO_DIR="$(cd "$SCRIPTS_DIR/.." && pwd)"
  SETUP_SH="$SCRIPTS_DIR/setup.sh"
  TMP="$(mktemp -d)"
  export HOME="$TMP/home"
  export SETUP_SKIP_NETWORK_INSTALLS=1
  mkdir -p "$HOME"
  export DOTFILES_PROFILE=work
}

teardown() {
  rm -rf "$TMP"
}

@test "setup.sh --profile records the selected profile so a later run needs no flag" {
  unset DOTFILES_PROFILE

  run "$SETUP_SH" --profile personal
  [ "$status" -eq 0 ]
  [ "$(cat "$HOME/.config/dotfiles/profile")" = "personal" ]

  run "$SETUP_SH"
  [ "$status" -eq 0 ]
  [ "$(cat "$HOME/.config/dotfiles/profile")" = "personal" ]
}

@test "setup.sh --profile switches a previously recorded profile" {
  unset DOTFILES_PROFILE
  "$SETUP_SH" --profile work > /dev/null

  run "$SETUP_SH" --profile personal

  [ "$status" -eq 0 ]
  [ "$(cat "$HOME/.config/dotfiles/profile")" = "personal" ]
  [ ! -e "$HOME/.config/dotfiles/profile.sh" ]
}

@test "setup.sh fails before touching HOME when no profile is selected" {
  unset DOTFILES_PROFILE

  run "$SETUP_SH"

  [ "$status" -ne 0 ]
  [[ "$output" == *"No profile selected"* ]]
  [ ! -e "$HOME/.bashrc" ]
}

@test "setup.sh rejects an unknown profile before touching HOME" {
  unset DOTFILES_PROFILE

  run "$SETUP_SH" --profile bogus

  [ "$status" -ne 0 ]
  [[ "$output" == *"Unknown profile: bogus"* ]]
  [ ! -e "$HOME/.bashrc" ]
  [ ! -e "$HOME/.config/dotfiles/profile" ]
}

@test "setup.sh does not record the profile when SETUP_DRY_RUN is set" {
  unset DOTFILES_PROFILE
  export SETUP_DRY_RUN=1

  run "$SETUP_SH" --profile work

  [ "$status" -eq 0 ]
  [ ! -e "$HOME/.config/dotfiles/profile" ]
}

@test "setup.sh prints a reminder to reload the shell config after completing" {
  run "$SETUP_SH"
  [ "$status" -eq 0 ]
  [[ "$output" == *"source ~/.bash_profile"* ]]
}

@test "setup.sh is safe to re-run" {
  run "$SETUP_SH"
  [ "$status" -eq 0 ]

  run "$SETUP_SH"

  [ "$status" -eq 0 ]
  [ -L "$HOME/.bashrc" ]
  [ ! -e "$HOME/.bashrc.bak" ]
}
