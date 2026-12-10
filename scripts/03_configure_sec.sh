#!/usr/bin/env bash
set -euo pipefail
IFS=$'\n\t'
trap 'echo "[ERROR] $0 baris $LINENO: $BASH_COMMAND" >&2' ERR

: "${OS_ID:?OS_ID belum diset (jalankan lewat deploy.sh)}"

case "$OS_ID" in
  ubuntu|debian)
    if grep -qi microsoft /proc/version; then
      echo "[INFO] WSL terdeteksi: firewall dikelola Windows, UFW dilewati."
    else
      sudo ufw allow 22/tcp
      sudo ufw allow 80/tcp
      sudo ufw --force enable
    fi
    ;;
  rhel|rocky|almalinux|fedora)
    sudo systemctl enable --now firewalld
    sudo firewall-cmd --permanent --add-service=ssh
    sudo firewall-cmd --permanent --add-service=http
    sudo firewall-cmd --reload
    if command -v getenforce >/dev/null 2>&1 && [ "$(getenforce)" != "Disabled" ]; then
      sudo setsebool -P httpd_can_network_connect 1
    fi
    ;;
  *)
    echo "[ERROR] Distro ${OS_ID} belum didukung!" >&2
    exit 1
    ;;
esac
echo "[SUCCESS] Firewall dikonfigurasi (hanya SSH dan HTTP)."

echo "[INFO] Menutup legacy network services yang rentan..."
for svc in telnet.socket rsh.socket rexec.socket tftp.socket avahi-daemon.service; do
  if systemctl is-active --quiet "$svc"; then
    sudo systemctl disable --now "$svc"
  fi
done

echo "[INFO] Menegakkan hak akses file sensitif..."
sudo chmod 0600 /etc/shadow /etc/gshadow
sudo chmod 0644 /etc/passwd /etc/group
sudo chmod 0440 /etc/sudoers

echo "[INFO] Mengunci akun sistem tidak aktif..."
for user in bin daemon adm lp sync shutdown halt mail operator games ftp; do
  if id "$user" &>/dev/null; then
    sudo passwd -l "$user" >/dev/null || true
  fi
done
echo "[SUCCESS] Hardening host selesai."
