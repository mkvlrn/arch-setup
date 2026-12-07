#!/usr/bin/env bash

# Sourced by setup.sh.

run_quiet() {
  local output_file status=0
  output_file=$(mktemp "${TMPDIR:-/tmp}/arch-setup-output.XXXXXXXX")
  "$@" >"$output_file" 2>&1 || status=$?
  if ((status != 0)); then
    cat -- "$output_file" >&2
  fi
  rm -f -- "$output_file"
  return "$status"
}

step() {
  local name=$1
  shift
  STEP_INDEX=$((STEP_INDEX + 1))
  printf '[%d/14] %s\n' "$STEP_INDEX" "$name"
  if ! run_quiet "$@"; then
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
