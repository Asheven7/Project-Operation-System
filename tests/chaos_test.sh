#!/usr/bin/env bash
set -uo pipefail

URL="${1:-http://127.0.0.1}"
LIMIT=10
DUMMY=/var/log/dummy_full.img
fail=0

pass_msg() { echo "[PASS] $1"; }
fail_msg() { echo "[FAIL] $1"; fail=$((fail + 1)); }
http_code() { curl -s -o /dev/null -w "%{http_code}" "${URL}/" || true; }

wait_for_200() {
  local timeout=$1 elapsed=0
  while [ "$elapsed" -lt "$timeout" ]; do
    if [ "$(http_code)" = "200" ]; then
      echo "$elapsed"
      return 0
    fi
    sleep 1
    elapsed=$((elapsed + 1))
  done
  return 1
}

cleanup() { sudo rm -f "$DUMMY"; }
trap cleanup EXIT

echo "[CHAOS 1] Kill paksa MariaDB"
sudo pkill -9 -x mariadbd || true
sleep 1
BODY=$(curl -s "${URL}/" || true)
if echo "$BODY" | grep -qi traceback; then
  fail_msg "Stack trace bocor saat database mati"
else
  pass_msg "Tidak ada stack trace saat database mati (HTTP $(http_code))"
fi
if T=$(wait_for_200 60); then
  pass_msg "Layanan pulih otomatis dalam ${T} detik"
else
  fail_msg "Layanan tidak pulih dalam 60 detik"
  sudo systemctl restart mariadb
fi

echo "[CHAOS 2] Tekanan disk: file 2 GB di /var/log"
sudo fallocate -l 2G "$DUMMY"
sudo logrotate -f /etc/logrotate.d/stack
sudo journalctl --vacuum-size=200M >/dev/null 2>&1
if systemctl is-active --quiet nginx && systemctl is-active --quiet webapp.service && [ "$(http_code)" = "200" ]; then
  pass_msg "Nginx dan webapp tetap aktif saat disk tertekan"
else
  fail_msg "Layanan terganggu saat disk tertekan"
fi
df -h /var/log | tail -n 1
sudo rm -f "$DUMMY"

echo "[CHAOS 3] Kill paksa webapp.service"
OLD_PID=$(systemctl show -p MainPID --value webapp.service)
if [ -z "$OLD_PID" ] || [ "$OLD_PID" = "0" ]; then
  fail_msg "webapp.service tidak berjalan (MainPID=0), skenario 3 dibatalkan"
  echo "Ringkasan chaos test: ${fail} skenario gagal"
  exit 1
fi
START=$(date +%s)
sudo kill -9 "$OLD_PID"
sleep 1
CODE=$(http_code)
if [ "$CODE" = "502" ] || [ "$CODE" = "503" ]; then
  pass_msg "Nginx menampilkan error ramah (HTTP ${CODE}) saat backend mati"
else
  fail_msg "Respons saat backend mati tidak sesuai (HTTP ${CODE})"
fi
if wait_for_200 "$LIMIT" >/dev/null; then
  ELAPSED=$(( $(date +%s) - START ))
  NEW_PID=$(systemctl show -p MainPID --value webapp.service)
  pass_msg "webapp pulih dalam ${ELAPSED} detik (PID ${OLD_PID} menjadi ${NEW_PID}), batas ${LIMIT} detik"
else
  fail_msg "webapp tidak pulih dalam ${LIMIT} detik"
fi

echo "Ringkasan chaos test: ${fail} skenario gagal"
[ "$fail" -eq 0 ]
