cd "$(dirname "${BASH_SOURCE[0]}")"

echo "==> Installing the Plymouth theme"
sudo mkdir -p /usr/share/plymouth/themes/tokyo-night
sudo cp theme/* /usr/share/plymouth/themes/tokyo-night/
sudo plymouth-set-default-theme tokyo-night

echo "==> Adding plymouth to the initramfs"
if ! grep -qE '^HOOKS=\(.*\bplymouth\b' /etc/mkinitcpio.conf; then
  sudo sed -i -E 's/^(HOOKS=\(base (udev|systemd))/\1 plymouth/' /etc/mkinitcpio.conf
fi

echo "==> Silencing the boot"
quiet_flags="quiet splash loglevel=3 rd.udev.log_level=3 systemd.show_status=false rd.systemd.show_status=false vt.global_cursor_default=0"
# A bare KERNEL_CMDLINE += would drop root= and cryptdevice=, so extend the cmdline already in use.
if grep -q '^KERNEL_CMDLINE' /etc/default/limine 2>/dev/null; then
  grep -qw splash /etc/default/limine ||
    echo "KERNEL_CMDLINE[default]+=\" $quiet_flags\"" | sudo tee -a /etc/default/limine >/dev/null
else
  [[ -s /etc/kernel/cmdline ]] ||
    sed 's/BOOT_IMAGE=[^ ]* //' /proc/cmdline | sudo tee /etc/kernel/cmdline >/dev/null
  grep -qw splash /etc/kernel/cmdline ||
    sudo sed -i "s/\$/ $quiet_flags/" /etc/kernel/cmdline
fi

echo "==> Keeping the splash on screen until sway draws"
sudo mkdir -p /etc/systemd/system/plymouth-quit.service.d
sudo cp retain-splash.conf /etc/systemd/system/plymouth-quit.service.d/

# Without disk encryption, autologin would leave the machine with no password at all.
if grep -qE 'cryptdevice=|rd\.luks\.' /proc/cmdline; then
  echo "==> Enabling autologin on tty1"
  sudo mkdir -p /etc/systemd/system/getty@tty1.service.d
  sed "s/USER/$USER/" autologin.conf | sudo tee /etc/systemd/system/getty@tty1.service.d/autologin.conf >/dev/null
else
  echo "==> Skipping autologin (root is not encrypted)"
fi

echo "==> Passing TRIM through the encrypted root"
for cmdline in /etc/default/limine /etc/kernel/cmdline; do
  [[ -f $cmdline ]] || continue
  grep -q allow-discards "$cmdline" ||
    sudo sed -i -E 's/(cryptdevice=[^ "]+)/\1:allow-discards/' "$cmdline"
done

if [[ $(findmnt -no FSTYPE /) == btrfs ]]; then
  echo "==> Snapshotting root on every pacman transaction"
  [[ -f /etc/snapper/configs/root ]] || sudo snapper -c root create-config /
  sudo snapper -c root set-config TIMELINE_CREATE=no NUMBER_LIMIT=10
  overlay_hook=btrfs-overlayfs
  grep -q '^HOOKS=(base systemd' /etc/mkinitcpio.conf && overlay_hook=sd-btrfs-overlayfs
  grep -qw "$overlay_hook" /etc/mkinitcpio.conf ||
    sudo sed -i -E "s/^(HOOKS=\(.*\bfilesystems\b)/\1 $overlay_hook/" /etc/mkinitcpio.conf
  sudo systemctl enable --now limine-snapper-sync.service snapper-cleanup.timer
fi

for conf in /boot/EFI/BOOT/limine.conf /boot/EFI/limine/limine.conf; do
  if sudo test -f "$conf" && sudo test -f /boot/limine.conf; then
    echo "==> Removing the conflicting $conf"
    sudo rm "$conf"
  fi
done

echo "==> Removing archinstall's UKI setup (limine-mkinitcpio-hook builds the boot files)"
sudo sh -c 'rm -f /etc/mkinitcpio.d/*.preset /boot/vmlinuz-* /boot/initramfs-*.img /boot/EFI/Linux/arch-*.efi'
if [[ $(cat /sys/firmware/efi/fw_platform_size 2>/dev/null) == 64 ]]; then
  sudo rm -f /boot/EFI/BOOT/BOOTIA32.EFI
fi

echo "==> Listing only Limine's own entries in the boot menu"
grep -qs '^FIND_BOOTLOADERS=no' /etc/default/limine ||
  echo 'FIND_BOOTLOADERS=no' | sudo tee -a /etc/default/limine >/dev/null
if sudo grep -q '^/EFI fallback$' /boot/limine.conf; then
  sudo limine-entry-tool --remove-entry "EFI fallback"
fi

echo "==> Rebuilding initramfs and boot entries"
sudo limine-update
