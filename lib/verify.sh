#!/usr/bin/env bash

# Sourced by setup.sh.

verify_check() {
  local name=$1
  shift
  CHECK_INDEX=$((CHECK_INDEX + 1))
  printf '[%d/13] %s\n' "$CHECK_INDEX" "$name"
  if ! "$@"; then
    CHECK_FAILURES=$((CHECK_FAILURES + 1))
  fi
}

verify_all() {
  CHECK_FAILURES=0
  verify_check 'Verify cloned repository' verify_repo
  verify_check 'Verify stowed makepkg files' verify_stow_tree makepkg
  verify_check 'Verify stowed system files' verify_stow_tree system
  verify_check 'Verify stowed secrets files' verify_stow_tree secrets
  verify_check 'Verify yay and mirrors' verify_yay
  verify_check 'Verify installed packages' verify_installed_packages
  verify_check 'Verify removed packages' verify_removed_packages
  verify_check 'Verify XDG user directories' verify_xdg_dirs
  verify_check 'Verify stowed user files' verify_stow_tree user
  verify_check 'Verify mise and its managed tools' verify_mise
  verify_check 'Verify rclone Proton Drive configuration' verify_rclone_proton
  verify_check 'Verify installed Nerd Fonts' verify_fonts
  verify_check 'Verify miscellaneous user settings' verify_user

  if ((CHECK_FAILURES)); then
    printf 'Verification failed (%d checks).\n' "$CHECK_FAILURES" >&2
    return 1
  fi
  printf 'Verification passed.\n'
}
