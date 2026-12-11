#!/usr/bin/env bash
set -euo pipefail
IFS=$'\n\t'
trap 'echo "[ERROR] $0 baris $LINENO: $BASH_COMMAND" >&2' ERR
CONF=/etc/sysctl.d/99-uk5-tuning.conf
sudo install -m 0644 configs/sysctl-tuning.conf "$CONF"
sudo sysctl -p "$CONF" >/dev/null
echo "[SUCCESS] Tuning kernel aktif: swappiness=$(sysctl -n vm.swappiness), somaxconn=$(sysctl -n net.core.somaxconn)"
