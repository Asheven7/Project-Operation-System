#!/usr/bin/env bash
set -euo pipefail

DB_NAME="${DB_NAME:-webappdb}"
DB_USER="${DB_USER:-webapp_user}"
DB_PASS="${DB_PASS:-WebappPass123}"

echo "[INFO] Menjalankan Module 04: Setup & Hardening MariaDB..."

sudo systemctl enable mariadb --now

# Hardening bind-address ke loopback (127.0.0.1)
if [ -d /etc/mysql/mariadb.conf.d ]; then
    sudo tee /etc/mysql/mariadb.conf.d/99-hardening.cnf > /dev/null << 'CONF'
[mysqld]
bind-address = 127.0.0.1
CONF
fi

sudo systemctl restart mariadb

sudo mysql -e "CREATE DATABASE IF NOT EXISTS \`${DB_NAME}\`;"
sudo mysql -e "CREATE USER IF NOT EXISTS '${DB_USER}'@'127.0.0.1' IDENTIFIED BY '${DB_PASS}';"
sudo mysql -e "CREATE USER IF NOT EXISTS '${DB_USER}'@'localhost' IDENTIFIED BY '${DB_PASS}';"
sudo mysql -e "GRANT ALL PRIVILEGES ON \`${DB_NAME}\`.* TO '${DB_USER}'@'127.0.0.1';"
sudo mysql -e "GRANT ALL PRIVILEGES ON \`${DB_NAME}\`.* TO '${DB_USER}'@'localhost';"
sudo mysql -e "FLUSH PRIVILEGES;"

echo "[SUCCESS] Hardening database diterapkan."
echo "[SUCCESS] Database ${DB_NAME} dan user ${DB_USER} siap."

