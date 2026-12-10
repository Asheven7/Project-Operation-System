#!/usr/bin/env bash
set -uo pipefail

BASELINE=/var/log/sys_baseline.sha256
ALERT_LOG=/var/log/fim_alert.log

if sha256sum --status -c "$BASELINE" 2>/dev/null; then
  logger -t fim -p auth.info "[FIM] Integritas file konfigurasi terverifikasi."
  exit 0
fi

MSG="[SECURITY ALERT] Perubahan file konfigurasi ilegal terdeteksi!"
logger -t fim -p auth.alert "$MSG"
{
  echo "$(date -Is) ${MSG}"
  sha256sum -c "$BASELINE" 2>/dev/null | grep -v ': OK$' || true
} >> "$ALERT_LOG"

if command -v mail >/dev/null 2>&1; then
  echo "TAMPERING DETECTED" | mail -s "ALERT" admin@sv.uns.ac.id
fi
exit 1
