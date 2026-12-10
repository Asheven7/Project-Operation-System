#!/usr/bin/env bash
set -euo pipefail
IFS=$'\n\t'
trap 'echo "[ERROR] $0 baris $LINENO: $BASH_COMMAND" >&2' ERR

sudo touch /var/log/fim_alert.log
sudo chmod 0600 /var/log/fim_alert.log

sudo install -m 0644 configs/logrotate-stack /etc/logrotate.d/stack

if [ -f /etc/logrotate.d/nginx ]; then
  sudo sed -i -E 's/rotate [0-9]+/rotate 30/' /etc/logrotate.d/nginx
fi

sudo logrotate -d /etc/logrotate.d/stack >/dev/null 2>&1
sudo journalctl --vacuum-time=30d >/dev/null 2>&1 || true
echo "[SUCCESS] Log rotation 30 hari aktif."
