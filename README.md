# arch-linux-setup

My personal Arch Linux setup: Sway, Tokyo Night, one command from a bare
`archinstall` to a configured system. Built for my own machines and taste,
not as a general-purpose distribution.

```bash
curl -fsSL https://raw.githubusercontent.com/MarioFronza/arch-linux-setup/main/boot.sh | bash
```

Starting from blank hardware? See [`QUICKSTART.md`](QUICKSTART.md): install
media through a working, SSH-reachable base system, then the command above.

## Screenshots

![Empty desktop with Waybar](screenshots/desktop.webp)
*Sway with Waybar on top: the menu button, workspaces, clock, volume,
Bluetooth, Wi-Fi, power profile, CPU, memory, battery and the power button.
Each one opens its menu or TUI on click.*

![tmux with Neovim and fastfetch](screenshots/terminal.webp)
*Alacritty running tmux, Neovim (LazyVim) on the left and a zsh shell with
the Starship prompt on the right.*

![btop](screenshots/btop.webp)
*btop for CPU, memory, disks, network and processes.*

![fuzzel launcher](screenshots/launcher.webp)
*fuzzel, the app launcher, on `Super+Space`.*

![System menu](screenshots/power-menu.webp)
*The system menu on `Super+/`, in fuzzel: Apps, Capture, Setup, Style and
System, each a submenu. `Super+Escape` opens System directly, and the Wi-Fi,
Bluetooth and Audio TUIs open in a floating terminal.*

## How it works

`boot.sh` installs git, clones this repo to `~/.local/share/arch-linux-setup` and
sources `install.sh`, which runs every `modules/*/install.sh` in order.

Each module is one self-contained directory: the script plus exactly the
files it copies. Adding or removing a module is adding or removing a
directory. They are numbered in dependency order, in steps of 5.

| Module | What it does |
|---|---|
| `05-packages` | pacman + AUR, GPU driver auto-detected via `lspci` |
| `10-udev` | USB wake-on-connect, battery charge thresholds |
| `15-dotfiles` | clones [dotfiles](https://github.com/MarioFronza/dotfiles) to `~/dotfiles` and runs its `install.sh`, which stows the Linux package set into `$HOME` |
| `20-zsh` | sets zsh as the login shell |
| `25-tmux` | clones tpm |
| `30-git` | seeds `~/.config/git/identity` with the name and email asked at the start |
| `35-pipx` | installs frida-tools from PyPI |
| `40-mise` | installs language/tool versions |
| `45-boot` | Plymouth password screen, silent boot, autologin on tty1 when the disk is encrypted (the disk password is then the only prompt), TRIM through LUKS, a snapper snapshot on every pacman transaction, listed in the Limine menu |
| `50-default-apps` | Firefox as default browser, Alacritty as default terminal |
| `55-power-profile` | performance power profile on machines without a battery |
| `60-docker` | starts docker on boot and lets your user run it without sudo |
| `65-services` | weekly TRIM and pacman cache cleanup, ufw denying incoming except ssh |
| `70-gaming` | loads ntsync at boot, which Proton 11 uses for faster Windows sync primitives |

Every file under `$HOME` comes from dotfiles as a symlink, so editing a
config on the machine edits the clone. Commit and push from `~/dotfiles`.
Claude Code's `settings.json` and btop's `btop.conf` are the exceptions:
they are copied once, because their apps rewrite them at runtime.

## After installing

What is left is interactive or account-bound, so `install.sh` stops short of
it. Do it in this order, after the reboot.

### 1. Network, bluetooth and the tailscale daemon

These take the network down, so run them from the machine's own console,
not over SSH:

```bash
bash ~/.local/share/arch-linux-setup/modules/05-packages/enable-services.sh
impala    # join a wifi network (bluetui for bluetooth)
```

### 2. SSH key

`signingkey` in `~/.config/git/identity` already points at this key:

```bash
ssh-keygen -t ed25519 -C "$(git config user.email)" -f ~/.ssh/id_ed25519
```

### 3. GitHub CLI and the key on GitHub

Log in, picking `GitHub.com`, `SSH` as the protocol, skipping the key upload
it offers, and authenticating in the browser:

```bash
gh auth login
gh auth refresh -h github.com -s admin:public_key,admin:ssh_signing_key
```

Add the key twice, once to push and once to sign commits:

```bash
gh ssh-key add ~/.ssh/id_ed25519.pub --type authentication --title "$(hostname)"
gh ssh-key add ~/.ssh/id_ed25519.pub --type signing --title "$(hostname)"
```

Let git verify your own signatures locally, and switch the dotfiles clone to
SSH so you can push from it:

```bash
printf '%s namespaces="git" %s\n' \
  "$(git config user.email)" "$(cut -d' ' -f1,2 ~/.ssh/id_ed25519.pub)" \
  > ~/.config/git/allowed_signers
git -C ~/dotfiles remote set-url origin git@github.com:MarioFronza/dotfiles.git
```

Check it:

```bash
ssh -T git@github.com              # "Hi <user>! You've successfully authenticated"
git -C ~/dotfiles log --show-signature -1
```

### 4. Tailscale

```bash
sudo tailscale up                       # prints a URL, open it to add the machine
sudo tailscale set --operator="$USER"   # run tailscale without sudo from now on
tailscale status
```

Disk partitioning, encryption and the bootloader stay with `archinstall`,
see [`QUICKSTART.md`](QUICKSTART.md).

If the install fails, fix the cause and re-run it. It is safe to run twice:

```bash
bash ~/.local/share/arch-linux-setup/install.sh
```
