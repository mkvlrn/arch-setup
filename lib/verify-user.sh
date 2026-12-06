#!/usr/bin/env bash

# Sourced by setup.sh.

verify_system_unit() {
  local unit=$1
  systemctl is-enabled --quiet "$unit" && systemctl is-active --quiet "$unit"
}

verify_user_unit() {
  local unit=$1
  if systemctl --user is-enabled --quiet "$unit" &&
    systemctl --user is-active --quiet "$unit"; then
    return 0
  fi
  printf 'User systemd unit is not enabled and active: %s\n' "$unit" >&2
  systemctl --user status --no-pager --full "$unit" || true
  journalctl --user -u "$unit" -n 50 --no-pager || true
  return 1
}

verify_user() {
  local username shell_path groups permissions other_permissions
  if ! username=$(id -un); then
    printf 'Could not determine current username\n' >&2
    return 1
  fi
  local entry
  if ! entry=$(getent passwd "$username"); then
    printf 'Could not find passwd entry for %s\n' "$username" >&2
    return 1
  fi
  IFS=: read -r _ _ _ _ _ _ shell_path <<<"$entry"
  local failures=0
  if [[ "$shell_path" != /usr/bin/fish ]]; then
    printf 'User %s has shell %s instead of /usr/bin/fish\n' "$username" "$shell_path" >&2
    failures=1
  fi

  if ! groups=$(id -nG "$username"); then
    printf 'Could not list groups for %s\n' "$username" >&2
    failures=1
    groups=''
  fi
  if [[ ! " $groups " =~ [[:space:]]docker([[:space:]]|$) ]]; then
    printf 'User %s is not in the docker group\n' "$username" >&2
    failures=1
  fi

  if ! permissions=$(stat -c '%A' "$HOME"); then
    printf 'Could not inspect permissions for %s\n' "$HOME" >&2
    failures=1
  else
    other_permissions=${permissions: -1}
    if [[ "$other_permissions" != x && "$other_permissions" != t ]]; then
      printf '%s is not traversable by other users\n' "$HOME" >&2
      failures=1
    fi
  fi

  verify_system_unit docker.socket || failures=1
  verify_system_unit paccache.timer || failures=1
  verify_user_unit ssh-agent.service || failures=1
  verify_user_unit proton-drive.service || failures=1

  local completion
  for completion in mise gh; do
    if [[ ! -e "$HOME/.config/fish/completions/$completion.fish" ]]; then
      printf 'Completion file for %s was not generated\n' "$completion" >&2
      failures=1
    fi
  done
  return "$failures"
}
