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

# TOTP validation depends on accurate guest time. Enable time sync and wait
# until the guest reports that it has synchronized before authenticating.
vm_step "Synchronizing VM clock"
# The quoted body runs on the VM and intentionally expands there.
# shellcheck disable=SC2016
ssh_vm '
  printf "%s\n" arch | sudo -S timedatectl set-ntp true
  for _ in $(seq 1 30); do
    if [ "$(timedatectl show -p NTPSynchronized --value)" = yes ]; then
      exit 0
    fi
    sleep 1
  done
  timedatectl status
  exit 1
'

# Copy the exact repository contents checked out for this PR, including Git
# metadata required by the user Stow step.
vm_step "Copying candidate repository to VM"
# shellcheck disable=SC2016
{
  printf '%s\0' .git
  git ls-files -z
} |
  tar --null --files-from=- -cf - |
  ssh_vm '
    mkdir -p "$HOME/repos/arch-setup"
    tar -C "$HOME/repos/arch-setup" -xf -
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
ssh_vm \
  "printf '%s\n' arch | sudo -S -v &&
   MISE_GITHUB_TOKEN='$mise_github_token' \
   MISE_ALWAYS_KEEP_DOWNLOAD=1 \
   CI=true \
   \"\$HOME/repos/arch-setup/setup.sh\""

# Run verification in a new login session so changes such as supplementary
# group membership are visible.
vm_step "Verifying machine state"
# This command is evaluated by the remote shell.
# shellcheck disable=SC2016
ssh_vm \
  'CI=true "$HOME/repos/arch-setup/setup.sh" --verify'
