#!/usr/bin/env bash

# Sourced by setup.sh.

step() {
  local name=$1
  shift
  STEP_INDEX=$((STEP_INDEX + 1))
  printf '[%d/15] %s\n' "$STEP_INDEX" "$name"
  if ! "$@"; then
    printf 'Failed: %s\n' "$name" >&2
    return 1
  fi
}

start_sudo_keepalive() {
  sudo -v
  (
    while sleep 10; do
      sudo -n -v || exit 1
    done
  ) &
  # shellcheck disable=SC2034
  SUDO_KEEPALIVE_PID=$!
}

run_privileged() {
  sudo -n "$@"
}
