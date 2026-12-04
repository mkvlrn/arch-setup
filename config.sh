#!/usr/bin/env bash

# Values are consumed by setup.sh after this file is sourced.
# shellcheck disable=SC2034

REPO_SSH='git@github.com:mkvlrn/arch-setup'
STOW_REPO_SSH='git@github.com:mkvlrn/arch-stow'

PACMAN_INSTALL=(base-devel git openssh reflector stow)
PACMAN_UNINSTALL=(vim)

YAY_PACKAGES=(
  age ark docker docker-buildx docker-compose dolphin ferdium-bin
  fuse3 fish ghostty kate kcalc less okular pacman-contrib
  power-profiles-daemon unzip wl-clipboard xdg-user-dirs yaak-bin zed
  zen-browser-bin
)

MISE_TOOLS=(
  aws-cli bun devcontainer-cli eza fastfetch github-cli github:getnf/getnf
  github:o2sh/onefetch
  go go:github.com/go-delve/delve/cmd/dlv go:github.com/josharian/impl
  go:golang.org/x/tools/gopls jq lazydocker node npm:npm-check-updates
  oh-my-posh rclone shellcheck shfmt usage yq
)

MISE_SETTINGS=(
  color_theme catppuccin
  disable_backends '["asdf"]'
  fetch_remote_versions_cache 1h
  go.set_gobin false
  go.set_goroot false
  minimum_release_age 1d
  not_found_auto_install false
  trusted_config_paths '["~/repos", "~/work"]'
  use_versions_host false
)

YAY_MIRRORLIST_PATH='/etc/pacman.d/mirrorlist'
YAY_MIRRORLIST_CHECK='# With:       reflector --latest 20 --protocol https --sort rate --save /etc/pacman.d/mirrorlist'

XDG_MKDIR=(documents downloads media proton repos work)
XDG_RMRF=(Desktop Documents Downloads Music Pictures Projects Public Templates Videos)
GETNF_FONTS=(Hack IosevkaTerm Noto ZedMono)
