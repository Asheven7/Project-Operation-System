#!/usr/bin/env bash
set -euo pipefail

APP_USER="${APP_USER:-webapp}"
APP_GROUP="${APP_GROUP:-webapp}"
APP_DIR="${APP_DIR:-/var/www/webapp}"

echo "[INFO] Menjalankan Module 05: Deploy Backend App & Systemd Service..."

# Memastikan group tersedia
if ! getent group "$APP_GROUP" >/dev/null; then
    sudo groupadd --system "$APP_GROUP"
fi

# Memastikan user tersedia
if ! id "$APP_USER" >/dev/null 2>&1; then
    sudo useradd --system -g "$APP_GROUP" \
        --home-dir "$APP_DIR" \
        --shell /usr/sbin/nologin "$APP_USER"
fi

# Membuat direktori aplikasi
sudo install -d -o "$APP_USER" -g "$APP_GROUP" "$APP_DIR"
sudo install -d -o "$APP_USER" -g "$APP_GROUP" "$APP_DIR/data"
sudo install -d -o "$APP_USER" -g "$APP_GROUP" /var/log/webapp

# Menyalin backend
sudo install -o "$APP_USER" -g "$APP_GROUP" -m 0644 \
    app/app.py "$APP_DIR/app.py"

# Membuat konfigurasi environment
sudo install -d -m 0750 /etc/webapp

if [ -f .env ]; then
    sudo install -m 0600 .env /etc/webapp/webapp.env
elif [ ! -f /etc/webapp/webapp.env ]; then
    echo "[ERROR] File .env tidak ditemukan."
    exit 1
fi

# Mengatur permission
sudo chown -R "$APP_USER:$APP_GROUP" "$APP_DIR"
sudo chown -R "$APP_USER:$APP_GROUP" /var/log/webapp

# Memasang konfigurasi systemd
sudo install -m 0644 systemd/webapp.service \
    /etc/systemd/system/webapp.service

# Mengaktifkan service
sudo systemctl daemon-reload
sudo systemctl enable webapp.service
sudo systemctl restart webapp.service

echo "[SUCCESS] webapp.service aktif."
