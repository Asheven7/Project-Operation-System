#!/usr/bin/env bash
set -euo pipefail

APP_USER="${APP_USER:-webapp}"
APP_GROUP="${APP_GROUP:-webapp}"
APP_DIR="${APP_DIR:-/var/www/webapp}"

echo "[INFO] Menjalankan Module 05: Deploy Backend App & Systemd Service..."

mkdir -p "${APP_DIR}"
cp -f app/app.py "${APP_DIR}/app.py"

if [ -f .env ]; then
    cp -f .env "${APP_DIR}/.env"
    chmod 0600 "${APP_DIR}/.env"
fi

chown -R "${APP_USER}:${APP_GROUP}" "${APP_DIR}"

cp -f systemd/webapp.service /etc/systemd/system/webapp.service
systemctl daemon-reload
systemctl enable webapp.service
systemctl restart webapp.service

echo "[SUCCESS] webapp.service aktif."
