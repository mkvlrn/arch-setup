#!/usr/bin/env bash

# Sourced by setup.sh.

verify_repo() {
  [[ -d "$REPO_DIR/.git" ]] || {
    printf 'Git metadata missing at %s/.git\n' "$REPO_DIR" >&2
    return 1
  }

  local remote revision status
  remote=$(git -C "$REPO_DIR" remote get-url origin)
  revision=$(git -C "$REPO_DIR" rev-parse HEAD)
  status=$(git -C "$REPO_DIR" status --porcelain)
  local failures=0
  if [[ "$remote" != "$REPO_SSH" ]]; then
    printf 'Expected origin %s, got %s\n' "$REPO_SSH" "$remote" >&2
    failures=1
  fi
  if [[ "$revision" != "$SETUP_REVISION" ]]; then
    printf 'Expected HEAD %s, got %s\n' "$SETUP_REVISION" "$revision" >&2
    failures=1
  fi
  if [[ -n "$status" ]]; then
    printf 'Setup repository is dirty:\n%s\n' "$status" >&2
    failures=1
  fi
  return "$failures"
}

verify_yay() {
  local failures=0
  if ! yay --version >/dev/null; then
    printf 'yay is not available\n' >&2
    failures=1
  else
    local installed_packages
    if installed_packages=$(yay -Qq); then
      local -a debug_packages=()
      mapfile -t debug_packages < <(grep -- '-debug$' <<<"$installed_packages" || true)
      if ((${#debug_packages[@]})); then
        printf 'Debug packages are installed: %s\n' "${debug_packages[*]}" >&2
        failures=1
      fi
    else
      printf 'Could not list installed packages with yay\n' >&2
      failures=1
    fi
  fi

  if ! grep -Fq -- "$YAY_MIRRORLIST_CHECK" "$YAY_MIRRORLIST_PATH"; then
    printf 'Mirror list was not generated with the expected Reflector command\n' >&2
    failures=1
  fi
  return "$failures"
}

verify_installed_packages() {
  local package failures=0
  for package in "${PACMAN_INSTALL[@]}" "${YAY_PACKAGES[@]}"; do
    if ! pacman -Q "$package" >/dev/null 2>&1; then
      printf 'Package is not installed: %s\n' "$package" >&2
      failures=1
    fi
  done
  return "$failures"
}

verify_removed_packages() {
  local package failures=0
  for package in "${PACMAN_UNINSTALL[@]}"; do
    if pacman -Q "$package" >/dev/null 2>&1; then
      printf 'Package should have been removed: %s\n' "$package" >&2
      failures=1
    fi
  done
  return "$failures"
}

verify_xdg_dirs() {
  local directory failures=0
  for directory in "${XDG_MKDIR[@]}"; do
    if [[ ! -d "$HOME/$directory" ]]; then
      printf 'Directory is missing: %s\n' "$HOME/$directory" >&2
      failures=1
    fi
  done
  for directory in "${XDG_RMRF[@]}"; do
    if [[ -e "$HOME/$directory" ]]; then
      printf 'Directory should have been removed: %s\n' "$HOME/$directory" >&2
      failures=1
    fi
  done
  return "$failures"
}

verify_mise() {
  local mise_path="$HOME/.local/bin/mise"
  if ! "$mise_path" --version >/dev/null; then
    printf 'mise is not available\n' >&2
    return 1
  fi

  local missing
  if ! missing=$("$mise_path" ls --global --missing --no-header); then
    printf 'Could not list mise-managed tools\n' >&2
    return 1
  fi
  if [[ -n "${missing//[[:space:]]/}" ]]; then
    printf 'mise tools are missing:\n%s\n' "$missing" >&2
    return 1
  fi
}

verify_rclone_proton() {
  "$HOME/.local/bin/mise" exec -- rclone config show proton |
    grep -q '^type[[:space:]]*=[[:space:]]*protondrive$'
}

verify_fonts() {
  local installed font failures=0
  local mise_path="$HOME/.local/bin/mise"
  if ! installed=$("$mise_path" exec github:getnf/getnf@latest -- getnf -l); then
    printf 'Could not list installed Nerd Fonts\n' >&2
    return 1
  fi
  for font in "${GETNF_FONTS[@]}"; do
    if [[ ! " $installed " =~ (^|[[:space:]])$font([[:space:]]|$) ]]; then
      printf 'Nerd Font is not installed: %s\n' "$font" >&2
      failures=1
    fi
  done
  return "$failures"
}
