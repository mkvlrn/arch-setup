#!/usr/bin/env bash

# Sourced by setup.sh.

install_initial_packages() {
  run_privileged pacman -Syu --noconfirm --needed "${PACMAN_INSTALL[@]}"
}

remove_unused_packages() {
  local package
  for package in "${PACMAN_UNINSTALL[@]}"; do
    if pacman -Q "$package" >/dev/null 2>&1; then
      run_privileged pacman -Rns --noconfirm "$package"
    fi
  done
}

restore_adopted_files() {
  git -C "$STOW_REPO_DIR" restore .
  git -C "$STOW_REPO_DIR" clean -fd
}

stow_package() {
  local package=$1
  local stow_args=(--no-folding)
  local target="$HOME"

  if [[ "$package" == system ]]; then
    target='/'
    run_privileged sed -i 's/^#Color/Color/' /etc/pacman.conf
    run_privileged stow "${stow_args[@]}" -d "$STOW_REPO_DIR" -t "$target" "$package"
    return
  fi

  stow_args+=(--adopt)
  stow "${stow_args[@]}" -d "$STOW_REPO_DIR" -t "$target" "$package"
  restore_adopted_files
}

install_yay() {
  local source_dir="${TMPDIR:-/tmp}/yay-bin"
  git clone https://aur.archlinux.org/yay-bin "$source_dir"
  (cd "$source_dir" && makepkg --noconfirm)
  run_privileged pacman -U --noconfirm "$source_dir"/*.pkg.tar.zst
  yay -Y --gendb
  yay -Y --devel --save
  run_privileged reflector --latest 20 --protocol https --sort rate --save "$YAY_MIRRORLIST_PATH"
  yay -Syu --noconfirm

  local -a debug_packages=()
  mapfile -t debug_packages < <(yay -Qq | grep -- '-debug$' || true)
  if ((${#debug_packages[@]})); then
    yay -Rnsu "${debug_packages[@]}"
  fi
}

install_yay_packages() {
  yay -S --noconfirm --needed "${YAY_PACKAGES[@]}"
}

install_mise() {
  local mise_path="$HOME/.local/bin/mise"
  local environment_file="$HOME/.config/environment.d/10-secrets.conf"

  curl https://mise.run | MISE_INSTALL_PATH="$mise_path" sh

  if [[ -f "$environment_file" ]]; then
    set -a
    # This file is managed by the secrets Stow package.
    # shellcheck disable=SC1090
    source "$environment_file"
    set +a
  fi
  GOPATH="$HOME/.go" "$mise_path" install
}

configure_xdg_dirs() {
  local -a create_paths=() remove_paths=()
  local directory
  for directory in "${XDG_MKDIR[@]}"; do
    create_paths+=("$HOME/$directory")
  done
  for directory in "${XDG_RMRF[@]}"; do
    remove_paths+=("$HOME/$directory")
  done

  xdg-user-dirs-update
  mkdir -p -- "${create_paths[@]}"
  rm -rf -- "${remove_paths[@]}"
}

secure_ssh_permissions() {
  local ssh_dir="$HOME/.ssh" ssh_file
  [[ -d "$ssh_dir" ]] || return 0

  chmod 700 -- "$ssh_dir" || return $?
  find "$ssh_dir" -type f -exec chmod 600 -- {} + || return $?
  while IFS= read -r -d '' ssh_file; do
    if [[ -f "$ssh_file" ]]; then
      chmod 600 -- "$ssh_file" || return $?
    fi
  done < <(find "$ssh_dir" -type l -print0)
}

configure_user() {
  local username
  username=$(id -un)
  local completions="$HOME/.config/fish/completions"
  local mise_path="$HOME/.local/bin/mise"

  run_privileged chsh -s /usr/bin/fish "$username"
  run_privileged usermod -aG docker "$username"
  chmod o+x "$HOME"
  run_privileged systemctl enable --now docker.socket
  run_privileged systemctl enable --now paccache.timer
  mkdir -p -- "$completions"
  systemctl --user daemon-reload
  systemctl --user enable --now ssh-agent.service
  systemctl --user enable --now proton-drive.service
  "$mise_path" completion fish >"$completions/mise.fish"
  "$mise_path" exec -- gh completion -s fish >"$completions/gh.fish"

  # Stow symlinks inherit permissive checkout modes; secure them before ssh-add.
  secure_ssh_permissions
  if [[ -n "${SSH_AUTH_SOCK:-}" ]]; then
    ssh-add -q "$HOME/.ssh/dev" </dev/null
    ssh-add -q "$HOME/.ssh/cb" </dev/null
  fi
}

configure_rclone_proton() {
  local secret_file="$HOME/.config/rclone/proton-secrets"
  local mise_path="$HOME/.local/bin/mise"
  local username password totp

  read_secret() {
    sed -n "s/^$1[[:space:]]*=[[:space:]]*//p" "$secret_file" |
      sed "s/^['\"]//; s/['\"]$//"
  }
  username=$(read_secret username)
  password=$(read_secret password)
  totp=$(read_secret totp)
  [[ -n "$username" && -n "$password" && -n "$totp" ]] ||
    fail 'rclone Proton Drive secrets are incomplete'

  "$mise_path" exec -- rclone config create --obscure proton protondrive \
    "username=$username" \
    "password=$password" \
    "otp_secret_key=$totp"
}
