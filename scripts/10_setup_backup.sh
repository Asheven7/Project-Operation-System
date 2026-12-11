#!/usr/bin/env bash
set -euo pipefail
IFS=$'\n\t'
trap 'echo "[ERROR] $0 baris $LINENO: $BASH_COMMAND" >&2' ERR

: "${DB_NAME:?Variabel DB_NAME wajib didefinisikan!}"

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONF_DIR=/etc/webapp
PASS_FILE="${CONF_DIR}/backup.pass"

echo "[INFO] Menyiapkan tabel deploy_log..."
sudo mysql "$DB_NAME" <<'SQL'
CREATE TABLE IF NOT EXISTS deploy_log (
  id INT AUTO_INCREMENT PRIMARY KEY,
  deployed_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  note VARCHAR(255) NOT NULL
);
INSERT INTO deploy_log (note)
SELECT note FROM (
  SELECT 'Deploy awal Milestone 3' AS note
  UNION ALL SELECT 'Konfigurasi Nginx dan aplikasi selesai'
  UNION ALL SELECT 'Hardening dan isolasi jaringan selesai'
) AS seed
WHERE (SELECT COUNT(*) FROM deploy_log) = 0;
SQL
echo "[SUCCESS] Tabel deploy_log siap."

sudo install -d -m 0755 "$CONF_DIR"
if [ ! -s "$PASS_FILE" ]; then
  openssl rand -base64 32 | sudo tee "$PASS_FILE" >/dev/null
  sudo chown root:root "$PASS_FILE"
  sudo chmod 0600 "$PASS_FILE"
  echo "[WARN] Passphrase backup baru dibuat di ${PASS_FILE}. Simpan salinannya di tempat aman!" >&2
fi
echo "DB_NAME=${DB_NAME}" | sudo tee "${CONF_DIR}/backup.env" >/dev/null
sudo chmod 0644 "${CONF_DIR}/backup.env"

sudo install -m 0750 "${ROOT_DIR}/scripts/backup_db.sh" /usr/local/sbin/webapp-backup.sh

if [ -d /run/systemd/system ]; then
  sudo install -m 0644 "${ROOT_DIR}/systemd/webapp-backup.service" /etc/systemd/system/webapp-backup.service
  sudo install -m 0644 "${ROOT_DIR}/systemd/webapp-backup.timer" /etc/systemd/system/webapp-backup.timer
  sudo systemctl daemon-reload
  sudo systemctl enable --now webapp-backup.timer
  echo "[SUCCESS] Timer backup harian aktif."
else
  echo "[WARN] systemd tidak aktif: timer backup dilewati." >&2
fi
