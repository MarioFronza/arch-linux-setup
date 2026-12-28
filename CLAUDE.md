# arch-linux-setup

Arch installer, Arch only: fresh `archinstall` to configured desktop, one command. Config
under `$HOME` comes from [dotfiles](https://github.com/MarioFronza/dotfiles)
via GNU Stow.

## Boundary

**dotfiles owns everything under `$HOME`.** arch-linux-setup owns everything else.

- Here: packages, GPU drivers, multilib, system files (`/etc`, udev,
  services), login shell, then clone dotfiles and stow it.
- Never carry a copy of a `$HOME` config file. If a config exists in both
  repos, it's a bug.

## Flow

```
curl .../boot.sh | bash
  boot.sh     install git, clone arch-linux-setup to ~/.local/share/arch-linux-setup
  install.sh  run modules/*/install.sh in order
    packages  pacman + AUR + GPU (lspci) + multilib + stow
    system    udev (laptop only), /etc files, chsh, plymouth + autologin
    dotfiles  clone dotfiles to ~/dotfiles, run its install.sh (stows the package set)
  point at README "After installing", offer reboot
```

- Modules: `modules/NN-name/install.sh`, numbered in steps of 5,
  self-contained. `15-dotfiles` clones and stows; later modules only do what
  stow cannot (chsh, tpm clone, git identity seed, pipx, mise install,
  /etc/xdg default apps).
- Tests: `bash test/dotfiles.sh` and `bash test/modules.sh`, against the
  sibling `../dotfiles` clone (override with `DOTFILES_REPO`).
- Hardware-agnostic: detect, never ask. Skip silently what doesn't apply.
  The one exception is the git name and email, asked once at the start of
  `install.sh` (skipped when `GIT_NAME`/`GIT_EMAIL` are set or the identity
  file exists).
- Re-runnable: running `install.sh` twice is safe (`--needed`, stow skips
  existing links, clones and seeds are guarded).
- Out of scope: partitioning, encryption, bootloader (archinstall), enabling
  network services (`enable-services.sh`, console only), anything
  account-bound (SSH keys, `gh auth login`, tailscale). README "After
  installing" lists them.

## Conventions

- Bash: modules are sourced by `install.sh` under `set -e` and start with
  `cd "$(dirname "${BASH_SOURCE[0]}")"`.
- Docs: README + QUICKSTART at the root. No per-module READMEs.
- Conventional commit prefixes. A change spanning both repos is two commits,
  dotfiles first (arch-linux-setup consumes it).
