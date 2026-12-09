#!/usr/bin/env bash
set -euo pipefail
IFS=$'\n\t'
trap 'echo "[ERROR] $0 baris $LINENO: $BASH_COMMAND" >&2' ERR

: "${APP_PORT:?Variabel APP_PORT wajib didefinisikan!}"
: "${DOMAIN_NAME:?Variabel DOMAIN_NAME wajib didefinisikan!}"

sudo rm -f /etc/nginx/sites-enabled/default

# Sengaja pakai kutip tunggal: envsubst butuh nama variabel literal
# shellcheck disable=SC2016
envsubst '${APP_PORT} ${DOMAIN_NAME}' < configs/nginx.conf.template \
  | sudo tee /etc/nginx/conf.d/webapp.conf >/dev/null

sudo nginx -t
sudo systemctl reload nginx
echo "[SUCCESS] Nginx reverse proxy aktif."
