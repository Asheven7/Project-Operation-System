#!/usr/bin/env bash
set -euo pipefail

IFS=$'\n\t'


SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

cd "$SCRIPT_DIR"


error_handler() {
  local line_no=$1
  local last_command=$2
  echo "[CRITICAL ERROR] Perintah '${last_command}' gagal di baris ${line_no}!" >&2

  exit 1

}
trap 'error_handler $LINENO "$BASH_COMMAND"' ERR

trap 'echo "[INFO] Skrip dibatalkan oleh pengguna."; exit 130' INT TERM


if [ ! -f .env ]; then

  echo "[ERROR] File .env tidak ditemukan! Salin dari env.example." >&2

  exit 1

fi

chmod 0600 .env

set -a

source .env

set +a

: "${DB_NAME:?Variabel DB_NAME wajib didefinisikan!}"

: "${DB_USER:?Variabel DB_USER wajib didefinisikan!}"

: "${DB_PASS:?Variabel DB_PASS wajib didefinisikan!}"

: "${APP_PORT:?Variabel APP_PORT wajib didefinisikan!}"

: "${DOMAIN_NAME:?Variabel DOMAIN_NAME wajib didefinisikan!}"


if [ -f /etc/os-release ]; then

  . /etc/os-release

  OS_ID="$ID"

else
  echo "[ERROR] OS tidak dikenali!" >&2

  exit 1

fi

export OS_ID

echo "[INFO] Distro terdeteksi: ${OS_ID}"

for step in scripts/01_setup_users.sh scripts/02_install_deps.sh \
            scripts/03_configure_sec.sh scripts/04_setup_database.sh \
            scripts/05_deploy_app.sh scripts/06_configure_nginx.sh \
            scripts/07_network_isolation.sh scripts/08_setup_fim.sh \
            scripts/09_setup_logging.sh scripts/10_setup_backup.sh \
            scripts/11_kernel_tuning.sh; do
  if [ ! -f "$step" ]; then
    echo "[ERROR] Modul ${step} tidak ditemukan!" >&2
    exit 1
  fi
  echo "[STEP] Menjalankan ${step}"
  bash "$step"
done


echo "[SUCCESS] Deployment selesai. Uji dengan: bash tests/health_check.sh"

