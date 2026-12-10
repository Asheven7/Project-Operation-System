#!/usr/bin/env bash
set -euo pipefail

IFS=$'\n\t'


ENVIRONMENT="production"
for arg in "$@"; do

  case "$arg" in

    --env=*)

      ENVIRONMENT="${arg#--env=}"

      ;;

    *)

      echo "[ERROR] Argumen tidak dikenal: ${arg}" >&2

      exit 2

      ;;

  esac

done


SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

REPO_DIR="$(dirname "$SCRIPT_DIR")"

cd "$REPO_DIR"


WORKDIR="$(mktemp -d /tmp/tbp-deploy.XXXXXX)"

START="$(date +%s)"


cleanup() {

  local code=$?

  rm -rf "$WORKDIR"

  if [ "$code" -ne 0 ]; then

    echo "[ROLLBACK] Deployment gagal dengan exit code ${code}; file sementara dibersihkan." >&2

  fi

}

trap cleanup EXIT

trap 'echo "[CRITICAL ERROR] Perintah ${BASH_COMMAND} gagal di baris ${LINENO}" >&2' ERR

trap 'echo "[INFO] Deployment dibatalkan oleh pengguna." >&2; exit 130' INT TERM


if [ "$(id -u)" -ne 0 ]; then

  echo "[ERROR] Jalankan dengan sudo: sudo ./scripts/deploy_all.sh --env=production" >&2

  exit 1

fi


echo "[INFO] Memeriksa konektivitas jaringan..."

if ! getent hosts github.com >/dev/null 2>&1; then

  echo "[ERROR] DNS atau jaringan tidak tersedia; deployment dihentikan sebelum ada perubahan." >&2

  exit 1

fi
if [ ! -f .env ]; then

  echo "[INFO] .env belum ada: dibuat otomatis dari env.example dengan password acak."

  cp env.example .env

  GEN_PASS="$(head -c 16 /dev/urandom | od -An -tx1 | tr -d ' \n')"

  sed -i "s/^DB_PASS=.*/DB_PASS=${GEN_PASS}/" .env

  chmod 0600 .env

fi


export APP_ENV="$ENVIRONMENT"

echo "[INFO] Menjalankan deploy.sh (environment: ${APP_ENV})"

bash "${REPO_DIR}/deploy.sh"


ELAPSED=$(( $(date +%s) - START ))

echo "[SUCCESS] Deployment selesai dalam ${ELAPSED} detik."

if [ "$ELAPSED" -gt 300 ]; then

  echo "[WARN] Durasi melebihi batas 5 menit (300 detik)." >&2

fi

