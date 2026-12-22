cd "$(dirname "${BASH_SOURCE[0]}")"

echo "==> Enabling weekly TRIM and pacman cache cleanup"
sudo systemctl enable fstrim.timer paccache.timer

echo "==> Enabling the firewall (deny incoming, allow ssh)"
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw allow ssh
sudo ufw --force enable
sudo systemctl enable ufw.service

echo "==> Routing docker published ports through the firewall"
sudo ufw-docker install
sudo systemctl restart ufw
