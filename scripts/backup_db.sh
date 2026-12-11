#!/usr/bin/env bash
set -euo pipefail
IFS=$'\n\t'
trap 'echo "[ERROR] $0 baris $LINENO: $BASH_COMMAND" >&2' ERR

CONF=/etc/webapp/backup.env
PASS_FILE=/etc/webapp/backup.pass
BACKUP_DIR=/var/backups/webapp
RETENTION_DAYS=14

if [ "$(id -u)" -ne 0 ]; then
  echo "[ERROR] Jalankan sebagai root (sudo)." >&2
  exit 1
fi

if [ -r "$CONF" ]; then
  # shellcheck disable=SC1090
  . "$CONF"
fi
: "${DB_NAME:?DB_NAME belum diset (cek ${CONF})}"

if [ ! -s "$PASS_FILE" ]; then
  echo "[ERROR] Passphrase ${PASS_FILE} tidak ditemukan." >&2
  exit 1
fi

umask 077
install -d -m 0700 "$BACKUP_DIR"
OUT="${BACKUP_DIR}/${DB_NAME}_$(date +%Y%m%d_%H%M%S).sql.gz.gpg"

mysqldump --single-transaction --routines "$DB_NAME" \
  | gzip -9 \
  | gpg --batch --yes --pinentry-mode loopback \
        --passphrase-file "$PASS_FILE" \
        --symmetric --cipher-algo AES256 \
        --output "$OUT"
chmod 0600 "$OUT"
echo "[SUCCESS] Backup tersimpan: ${OUT}"

find "$BACKUP_DIR" -maxdepth 1 -type f -name "${DB_NAME}_*.sql.gz.gpg" \
  -mtime +"$RETENTION_DAYS" -print -delete
echo "[INFO] Retensi ${RETENTION_DAYS} hari diterapkan."
