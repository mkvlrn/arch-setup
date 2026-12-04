#!/bin/sh

set -eu

mise_github_token="${MISE_GITHUB_TOKEN:?MISE_GITHUB_TOKEN is required}"

# Run a command inside the ephemeral Arch VM.
ssh_vm() {
  sshpass -p arch ssh \
    -p 2222 \
    -o StrictHostKeyChecking=no \
    -o UserKnownHostsFile=/dev/null \
    -o LogLevel=ERROR \
    arch@127.0.0.1 \
    "$@"
}

# Copy files between the runner and the Arch VM using the same ephemeral SSH
# connection settings as ssh_vm.
scp_vm() {
  sshpass -p arch scp \
    -P 2222 \
    -o StrictHostKeyChecking=no \
    -o UserKnownHostsFile=/dev/null \
    -o LogLevel=ERROR \
    "$@"
}

# Make VM preparation work visible in the Actions log.
vm_step() {
  printf '\n🖥️  %s\n' "$1"
}

# Hide command output on success while preserving diagnostics on failure.
run_vm_quiet() {
  output_file=$(mktemp)
  status=0
  ssh_vm "$@" >"$output_file" 2>&1 || status=$?
  if [ "$status" -ne 0 ]; then
    cat "$output_file" >&2
  fi
  rm -f "$output_file"
  return "$status"
}

# Stream bracketed setup progress immediately and buffer other output in case
# the remote command fails.
run_vm_steps() {
  output_dir=$(mktemp -d)
  output_pipe="$output_dir/output"
  error_file="$output_dir/errors"
  mkfifo "$output_pipe"

  ssh_vm "$@" >"$output_pipe" 2>&1 &
  ssh_pid=$!
  awk -v error_file="$error_file" '
    /^\[[0-9][0-9]*\/[0-9][0-9]*\] / {
      print
      fflush()
      next
    }
    {
      print >> error_file
      fflush(error_file)
    }
  ' "$output_pipe"

  status=0
  wait "$ssh_pid" || status=$?
  if [ "$status" -ne 0 ] && [ -s "$error_file" ]; then
    cat "$error_file" >&2
  fi
  rm -rf "$output_dir"
  return "$status"
}

# TOTP validation depends on accurate guest time. Enable time sync and wait
# until the guest reports that it has synchronized before authenticating.
vm_step "Synchronizing VM clock"
# The quoted body runs on the VM and intentionally expands there.
# shellcheck disable=SC2016
run_vm_quiet '
  printf "%s\n" arch | sudo -S -p "" timedatectl set-ntp true
  for _ in $(seq 1 30); do
    if [ "$(timedatectl show -p NTPSynchronized --value)" = yes ]; then
      exit 0
    fi
    sleep 1
  done
  timedatectl status
  exit 1
'

# The minimal Arch image does not include Git. Match the curl bootstrap by
# installing it before cloning the checked-out commit bundle.
vm_step "Installing Git in VM"
# shellcheck disable=SC2016
run_vm_quiet 'printf "%s\n" arch | sudo -S -p "" pacman -Syu --noconfirm --needed git'

# Transfer the checked-out commit as a Git bundle so the VM gets a valid
# checkout even when the Actions checkout is shallow or detached.
vm_step "Bundling candidate repository for VM"
git bundle create /tmp/arch-setup.bundle HEAD
scp_vm /tmp/arch-setup.bundle arch@127.0.0.1:/tmp/arch-setup.bundle

vm_step "Cloning candidate repository in VM"
# shellcheck disable=SC2016
run_vm_quiet '
  mkdir -p "$HOME/repos"
  git clone /tmp/arch-setup.bundle "$HOME/repos/arch-setup"
  rm /tmp/arch-setup.bundle
  git -C "$HOME/repos/arch-setup" rev-parse --verify HEAD
'

# Copy the private stow repository, including Git metadata used to restore
# adopted files and verify the stow source paths.
vm_step "Copying private stow repository to VM"
# The quoted body runs on the VM and intentionally expands there.
# shellcheck disable=SC2016
tar -C arch-stow -cf - . |
  ssh_vm '
    mkdir -p "$HOME/repos/arch-stow"
    tar -C "$HOME/repos/arch-stow" -xf -
  '

# MISE_GITHUB_TOKEN belongs to the runner environment, so explicitly forward it
# to the installer process inside the VM.
vm_step "Running arch-setup"
run_vm_steps \
  "printf '%s\n' arch | sudo -S -p '' -v &&
   MISE_GITHUB_TOKEN='$mise_github_token' \
   MISE_ALWAYS_KEEP_DOWNLOAD=1 \
   CI=true \
   \"\$HOME/repos/arch-setup/setup.sh\""

# Run verification in a new login session so changes such as supplementary
# group membership are visible.
vm_step "Verifying machine state"
# This command is evaluated by the remote shell.
# shellcheck disable=SC2016
run_vm_steps \
  'CI=true "$HOME/repos/arch-setup/setup.sh" --verify'
