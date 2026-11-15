cd "$(dirname "${BASH_SOURCE[0]}")"

echo "==> Loading ntsync at boot so Proton can use it"
echo ntsync | sudo tee /etc/modules-load.d/ntsync.conf >/dev/null
sudo modprobe ntsync
