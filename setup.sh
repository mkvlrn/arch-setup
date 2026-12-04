#!/usr/bin/env bash

set -Eeuo pipefail
IFS=$'\n\t'

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=config.sh
source "$SCRIPT_DIR/config.sh"

REPO_DIR="$SCRIPT_DIR"
STOW_REPO_DIR="$HOME/repos/arch-stow"
TEMP_DIR=''
SUDO_KEEPALIVE_PID=''
STEP_INDEX=0
CHECK_INDEX=0
CHECK_FAILURES=0
VERIFY_ONLY=false

# shellcheck source=lib/common.sh
source "$SCRIPT_DIR/lib/common.sh"
# shellcheck source=lib/repositories.sh
source "$SCRIPT_DIR/lib/repositories.sh"
# shellcheck source=lib/steps.sh
source "$SCRIPT_DIR/lib/steps.sh"
# shellcheck source=lib/verify-stow.sh
source "$SCRIPT_DIR/lib/verify-stow.sh"
# shellcheck source=lib/verify-system.sh
source "$SCRIPT_DIR/lib/verify-system.sh"
# shellcheck source=lib/verify-user.sh
source "$SCRIPT_DIR/lib/verify-user.sh"
# shellcheck source=lib/verify.sh
source "$SCRIPT_DIR/lib/verify.sh"

usage() {
  printf 'Usage: %s [--verify]\n' "${0##*/}"
}

fail() {
  printf 'Error: %s\n' "$*" >&2
  exit 1
}

cleanup() {
  if [[ -n "$SUDO_KEEPALIVE_PID" ]]; then
    kill "$SUDO_KEEPALIVE_PID" 2>/dev/null || true
    wait "$SUDO_KEEPALIVE_PID" 2>/dev/null || true
  fi
  if [[ -n "$TEMP_DIR" ]]; then
    rm -rf -- "$TEMP_DIR"
  fi
}
trap cleanup EXIT

case "${1:-}" in
--verify)
  VERIFY_ONLY=true
  shift
  ;;
--help | -h)
  usage
  exit 0
  ;;
'')
  ;;
*)
  usage >&2
  exit 2
  ;;
esac
[[ $# -eq 0 ]] || {
  usage >&2; exit 2
}

SETUP_REVISION=$(git -C "$REPO_DIR" rev-parse --verify HEAD 2>/dev/null) ||
  fail 'run setup.sh from an arch-setup Git checkout'

if [[ "$VERIFY_ONLY" == true ]]; then
  verify_all
  exit
fi

start_sudo_keepalive
step 'Installing base packages with pacman' install_initial_packages
step 'Removing unused packages' remove_unused_packages
step 'Configure setup repository remote' configure_setup_repo
step 'Clone or verify stow repository' clone_stow_repo
step 'Stow makepkg files' stow_package makepkg
step 'Stow system files' stow_package system
step 'Stow secrets files' stow_package secrets
step 'Install yay and update mirrors' install_yay
step 'Install configured packages with yay' install_yay_packages
step 'Install mise and managed tools' install_mise
step 'Install configured fonts' install_fonts
step 'Rework XDG user directories' configure_xdg_dirs
step 'Stow user files' stow_package user
step 'Configure rclone Proton Drive' configure_rclone_proton
step 'Configure user settings' configure_user
printf 'Done.\n'
