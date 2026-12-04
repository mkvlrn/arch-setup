#!/usr/bin/env bash

# Sourced by setup.sh.

configure_setup_repo() {
  [[ -d "$REPO_DIR/.git" ]] || fail "no setup Git repository at '$REPO_DIR'"
  git -C "$REPO_DIR" remote set-url origin "$REPO_SSH"
}

clone_stow_repo() {
  if [[ "${CI:-}" == true ]]; then
    [[ -d "$STOW_REPO_DIR/.git" ]] || fail "no stow Git repository at '$STOW_REPO_DIR'"
    return
  fi

  TEMP_DIR=$(mktemp -d "${TMPDIR:-/tmp}/arch-setup.XXXXXXXX")
  local key_file="$TEMP_DIR/arch-stow-bootstrap"
  local source_key="$SCRIPT_DIR/arch-stow-bootstrap"
  [[ -r "$source_key" ]] || fail "encrypted bootstrap key not found at '$source_key'"
  cp -- "$source_key" "$key_file"
  chmod 600 "$key_file"

  printf 'Unlock the arch-stow SSH key when prompted.\n'
  # The child shell receives paths as positional parameters, not interpolated code.
  # shellcheck disable=SC2016
  ssh-agent bash -c '
    set -Eeuo pipefail
    unset SSH_ASKPASS SSH_ASKPASS_REQUIRE DISPLAY
    ssh-add -t 10m "$1"
    printf -v quoted_key '%q' "$1"
    GIT_SSH_COMMAND="ssh -i $quoted_key -o IdentitiesOnly=yes -o StrictHostKeyChecking=accept-new" \
      git clone "$2" "$3"
  ' bash "$key_file" "$STOW_REPO_SSH" "$STOW_REPO_DIR"
  rm -rf -- "$TEMP_DIR"
  TEMP_DIR=''
}
