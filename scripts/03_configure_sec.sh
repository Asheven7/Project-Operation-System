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
