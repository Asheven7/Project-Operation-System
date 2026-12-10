#!/usr/bin/env bash
set -euo pipefail
IFS=$'\n\t'

CONF=/etc/webapp/backup.env
MIN_ROWS="${1:-3}"

if [ -r "$CONF" ]; then
  # shellcheck disable=SC1090
  . "$CONF"
fi
: "${DB_NAME:?DB_NAME belum diset}"

EXISTS="$(sudo mysql -NBe "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema='${DB_NAME}' AND table_name='deploy_log'")"
if [ "$EXISTS" -ne 1 ]; then
  echo "[FAIL] Tabel deploy_log tidak ada!" >&2
  exit 1
fi

COUNT="$(sudo mysql -NBe "SELECT COUNT(*) FROM \`${DB_NAME}\`.deploy_log")"
if [ "$COUNT" -lt "$MIN_ROWS" ]; then
  echo "[FAIL] deploy_log hanya berisi ${COUNT} baris (minimal ${MIN_ROWS})!" >&2
  exit 1
fi
echo "[PASS] deploy_log berisi ${COUNT} baris (minimal ${MIN_ROWS})."
