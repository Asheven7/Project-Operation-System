#!/usr/bin/env bash
set -euo pipefail
IFS=$'\n\t'
trap 'echo "[ERROR] $0 baris $LINENO: $BASH_COMMAND" >&2' ERR

CONF=/etc/webapp/backup.env
PASS_FILE=/etc/webapp/backup.pass
BACKUP_DIR=/var/backups/webapp

if [ "$(id -u)" -ne 0 ]; then
  echo "[ERROR] Jalankan dengan: sudo bash scripts/restore_db.sh [file-backup]" >&2
  exit 1
fi

# shellcheck disable=SC1090
. "$CONF"
: "${DB_NAME:?DB_NAME belum diset}"

FILE="${1:-}"
if [ -z "$FILE" ]; then
  [ -d "$BACKUP_DIR" ] || { echo "[ERROR] Folder ${BACKUP_DIR} tidak ada." >&2; exit 1; }
  FILE="$(find "$BACKUP_DIR" -maxdepth 1 -type f -name "${DB_NAME}_*.sql.gz.gpg" | sort | tail -n 1)"
fi
if [ -z "$FILE" ] || [ ! -f "$FILE" ]; then
  echo "[ERROR] File backup tidak ditemukan." >&2
  exit 1
fi

echo "[INFO] Memulihkan database ${DB_NAME} dari: ${FILE}"
gpg --batch --quiet --pinentry-mode loopback \
    --passphrase-file "$PASS_FILE" --decrypt "$FILE" \
  | gunzip \
  | mysql "$DB_NAME"
echo "[SUCCESS] Pemulihan database selesai."
