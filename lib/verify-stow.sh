#!/usr/bin/env bash

# Sourced by setup.sh.

resolve_stow_target() {
  if [[ "$1" == system ]]; then
    printf '/'
  else
    printf '%s' "$HOME"
  fi
}

verify_stow_tree() {
  local package=$1
  local source_root="$STOW_REPO_DIR/$package"
  local target_root
  target_root=$(resolve_stow_target "$package")
  local source relative destination source_real destination_real failures=0

  [[ -d "$source_root" ]] || {
    printf 'Missing Stow package directory: %s\n' "$source_root" >&2
    return 1
  }

  while IFS= read -r -d '' source; do
    case "${source##*/}" in
    .gitkeep | .stow-local-ignore) continue ;;
    esac
    relative=${source#"$source_root"/}
    destination="$target_root/$relative"

    if [[ ! -L "$destination" ]]; then
      printf '%s is not a symlink\n' "$destination" >&2
      failures=1
      continue
    fi
    if ! source_real=$(readlink -f -- "$source") ||
      ! destination_real=$(readlink -f -- "$destination"); then
      printf 'Cannot resolve Stow link: %s\n' "$destination" >&2
      failures=1
      continue
    fi
    if [[ "$source_real" != "$destination_real" ]]; then
      printf '%s points to %s instead of %s\n' \
        "$destination" "$destination_real" "$source_real" >&2
      failures=1
    fi
  done < <(find "$source_root" \( -type f -o -type l \) -print0)

  return "$failures"
}
