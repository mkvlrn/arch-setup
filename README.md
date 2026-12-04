# arch-setup

Bash installer for configuring my Arch Linux machines. This repository is the installer release: there is no generated binary or release asset. The setup repo stays separate from the private `arch-stow` repo; setup uses the encrypted bootstrap SSH key in this repo to clone `arch-stow`.

## Run

The stable curl bootstrap remains `index.html` (a POSIX shell script despite its filename):

```sh
curl -fsSL https://raw.githubusercontent.com/mkvlrn/arch-setup/main/index.html | sh
```

It ensures Git is available, clones or fast-forwards this repo at `~/repos/arch-setup` over HTTPS, and runs its `setup.sh`. Setup prompts for the `arch-stow` key passphrase and unlocks that encrypted key locally. Use `~/repos/arch-setup/setup.sh --verify` to check the installed machine without changing it.

## Structure

- `setup.sh` is the entry point and setup-step orchestrator.
- `config.sh` holds machine and package settings.
- `lib/` contains smaller modules for repository setup, install steps, and verification.
- `arch-stow-bootstrap` is the encrypted SSH key used to clone the private `arch-stow` repo.

`mise lint`, `mise test`, and `mise format` run ShellCheck, Bash syntax checks, and shfmt. The installer itself does not use Go; the configured Go tools remain part of the workstation setup.
