#!/usr/bin/env bash
set -euo pipefail
IFS=$'\n\t'
trap 'echo "[ERROR] $0 baris $LINENO: $BASH_COMMAND" >&2' ERR

BASELINE=/var/log/sys_baseline.sha256
CANDIDATES=(
  /etc/passwd
  /etc/shadow
  /etc/ssh/sshd_config
  /etc/ssh/sshd_config.d/00-hardening.conf
  /etc/nginx/nginx.conf
  /etc/nginx/conf.d/webapp.conf
  /etc/systemd/system/webapp.service
)

FILES=()
for f in "${CANDIDATES[@]}"; do
  if [ -f "$f" ]; then
    FILES+=("$f")
  fi
done

echo "[INFO] Membuat baseline SHA-256 untuk ${#FILES[@]} file kritis..."
sudo install -m 0600 /dev/null "$BASELINE"
sudo sha256sum "${FILES[@]}" | sudo tee "$BASELINE" >/dev/null

sudo install -m 0755 scripts/check_integrity.sh /usr/local/bin/check_integrity.sh
sudo install -m 0644 systemd/integrity-check.service /etc/systemd/system/integrity-check.service
sudo install -m 0644 systemd/integrity-check.timer /etc/systemd/system/integrity-check.timer
sudo systemctl daemon-reload
sudo systemctl enable --now integrity-check.timer

sudo /usr/local/bin/check_integrity.sh
echo "[SUCCESS] FIM aktif dan baseline terverifikasi."
