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
  power-profiles-daemon ttf-hack-nerd ttf-iosevkaterm-nerd ttf-noto-nerd
  ttf-zed-mono-nerd unzip wl-clipboard xdg-user-dirs yaak-bin zed
  zen-browser-bin
)

YAY_MIRRORLIST_PATH='/etc/pacman.d/mirrorlist'
YAY_MIRRORLIST_CHECK='# With:       reflector --latest 20 --protocol https --sort rate --save /etc/pacman.d/mirrorlist'

XDG_MKDIR=(documents downloads media proton repos work)
XDG_RMRF=(Desktop Documents Downloads Music Pictures Projects Public Templates Videos)
