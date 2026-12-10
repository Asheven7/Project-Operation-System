#!/usr/bin/env bash
nano +61 scripts/07_network_isolation.shset -euo pipefail
IFS=$'\n\t'
trap 'echo "[ERROR] $0 baris $LINENO: $BASH_COMMAND" >&2' ERR

: "${OS_ID:?OS_ID belum diset (jalankan lewat deploy.sh)}"

case "$OS_ID" in
  ubuntu|debian)
    if grep -qi microsoft /proc/version; then
      echo "[INFO] WSL terdeteksi: firewall dikelola Windows Defender, UFW dilewati."
    else
      sudo ufw default deny incoming
      sudo ufw default allow outgoing
      sudo ufw allow 22/tcp
      sudo ufw allow 80/tcp
      sudo ufw allow 443/tcp
      sudo ufw deny 3306/tcp
      sudo ufw deny 8000/tcp
      sudo ufw --force enable
    fi
    ;;
  rhel|rocky|almalinux|fedora)
    sudo systemctl enable --now firewalld
    for svc in ssh http https; do
      sudo firewall-cmd --permanent --zone=public --add-service="$svc"
    done
    for port in 3306/tcp 8000/tcp; do
      sudo firewall-cmd --permanent --zone=public --remove-port="$port" || true
    done
    sudo firewall-cmd --reload
    ;;
  *)
    echo "[ERROR] Distro ${OS_ID} belum didukung!" >&2
    exit 1
    ;;
esac

for port in 3306 8000; do
  if ss -ltnH "sport = :${port}" | grep -qv 127.0.0.1; then
    echo "[CRITICAL] Port ${port} terekspos selain di loopback!" >&2
    exit 1
  fi
done
echo "[SUCCESS] Port 3306 dan 8000 hanya di loopback."

BIND="$(sudo mariadb -NBe 'SELECT @@bind_address')"
if [ "$BIND" != "127.0.0.1" ]; then
  echo "[CRITICAL] bind-address MariaDB adalah ${BIND}, harus 127.0.0.1!" >&2
  exit 1
fi
echo "[SUCCESS] MariaDB bind-address 127.0.0.1."

SSHD_DROPIN=/etc/ssh/sshd_config.d/00-hardening.conf
AUTH_KEYS="${HOME}/.ssh/authorized_keys"

if [ -d /etc/ssh/sshd_config.d ] && [ -x /usr/sbin/sshd ]; then
  if [ -s "$AUTH_KEYS" ]; then
    sudo install -m 0644 configs/sshd_hardening.conf "$SSHD_DROPIN"
    sudo sshd -t
        if systemctl is-active --quiet ssh; then
      sudo systemctl reload ssh
    elif systemctl is-active --quiet sshd; then
      sudo systemctl reload sshd
    else
      echo "[INFO] Service SSH tidak aktif: konfigurasi berlaku saat SSH dinyalakan."
    fi
    echo "[SUCCESS] SSH key-only aktif."
  else
    echo "[WARN] authorized_keys kosong: SSH key-only dilewati agar tidak terkunci." >&2
  fi
else
  echo "[INFO] OpenSSH server tidak terpasang: hardening SSH dilewati."
fi
