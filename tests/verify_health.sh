#!/usr/bin/env bash
set -uo pipefail
IFS=$'\n\t'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PASS_FILE=/etc/webapp/backup.pass
BACKUP_DIR=/var/backups/webapp
FULL=0
FAIL=0

if [ "${1:-}" = "--full" ]; then FULL=1; fi
if [ -r /etc/webapp/backup.env ]; then
  # shellcheck disable=SC1091
  . /etc/webapp/backup.env
fi

pass() { echo "[PASS] $*"; }
fail() { echo "[FAIL] $*" >&2; FAIL=1; }

for svc in mariadb nginx webapp; do
  if systemctl is-active --quiet "$svc"; then pass "Service ${svc} aktif"; else fail "Service ${svc} tidak aktif"; fi
done

CODE="$(curl -s -m 5 -o /dev/null -w '%{http_code}' http://127.0.0.1/ || true)"
if [ "$CODE" = "200" ]; then pass "Nginx merespons HTTP 200"; else fail "Nginx merespons HTTP ${CODE:-000}"; fi

for port in 3306 8000; do
  if ss -ltnH "sport = :${port}" | grep -qv 127.0.0.1; then
    fail "Port ${port} terekspos selain di loopback"
  else
    pass "Port ${port} hanya di loopback"
  fi
done

if [ "$FULL" -eq 1 ]; then
  if systemctl is-enabled --quiet webapp-backup.timer && systemctl is-active --quiet webapp-backup.timer; then
    pass "Timer backup harian aktif"
  else
    fail "Timer backup harian tidak aktif"
  fi

  LATEST="$(sudo find "$BACKUP_DIR" -maxdepth 1 -type f -name "${DB_NAME:-webappdb}_*.sql.gz.gpg" 2>/dev/null | sort | tail -n 1)"
  if [ -z "$LATEST" ]; then
    fail "Belum ada file backup di ${BACKUP_DIR}"
  else
    pass "Backup terbaru: ${LATEST}"
    PERM="$(sudo stat -c %a "$LATEST")"
    if [ "$PERM" = "600" ]; then pass "Permission backup 0600"; else fail "Permission backup ${PERM} (harus 600)"; fi
    if sudo gpg --batch --quiet --pinentry-mode loopback --passphrase-file "$PASS_FILE" --decrypt "$LATEST" | gunzip -t 2>/dev/null; then
      pass "Backup bisa didekripsi dan arsipnya valid"
    else
      fail "Backup gagal didekripsi atau arsip rusak"
    fi
  fi

  if bash "${SCRIPT_DIR}/verify_db_records.sh"; then pass "Data deploy_log lengkap"; else fail "Data deploy_log tidak lengkap"; fi
fi

if [ "$FAIL" -eq 0 ]; then
  echo "[SUCCESS] Seluruh pemeriksaan lulus."
else
  echo "[CRITICAL] Ada pemeriksaan yang gagal." >&2
fi
exit "$FAIL"
