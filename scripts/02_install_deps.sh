#!/usr/bin/env bash
set -euo pipefail
IFS=$'\n\t'
trap 'echo "[ERROR] $0 baris $LINENO: $BASH_COMMAND" >&2' ERR

: "${OS_ID:?OS_ID belum diset (jalankan lewat deploy.sh)}"

case "$OS_ID" in
  rhel|rocky|almalinux|fedora)
    echo "[INFO] Instalasi paket pada keluarga RHEL..."
    sudo dnf install -y nginx mariadb-server python3 python3-pip gettext firewalld
    ;;
  ubuntu|debian)
    echo "[INFO] Instalasi paket pada keluarga Debian/Ubuntu..."
    sudo apt-get -o DPkg::Lock::Timeout=120 update -y
    sudo env DEBIAN_FRONTEND=noninteractive apt-get -o DPkg::Lock::Timeout=120 install -y \
      nginx mariadb-server python3 python3-pip gettext-base ufw openssh-server
    ;;
  *)
    echo "[ERROR] Distro ${OS_ID} belum didukung!" >&2
    exit 1
    ;;
esac

sudo systemctl enable --now mariadb
sudo systemctl enable --now nginx
