#!/usr/bin/env bash
set -euo pipefail
IFS=$'\n\t'

URL="${1:-http://127.0.0.1}"
APP_PORT="${APP_PORT:-8000}"
pass=0
fail=0

check() {
  local name=$1
  shift
  if "$@" >/dev/null 2>&1; then
    echo "[PASS] ${name}"
    pass=$((pass + 1))
  else
    echo "[FAIL] ${name}"
    fail=$((fail + 1))
  fi
}

backend_loopback() { ss -ltnH "sport = :${APP_PORT}" | grep -q 127.0.0.1; }
db_not_public() { ! ss -ltnH "sport = :3306" | grep -qv 127.0.0.1; }
webapp_nonroot() {
  local pid
  pid=$(systemctl show -p MainPID --value webapp.service)
  [ "$(ps -o user= -p "$pid" | tr -d ' ')" = "webapp" ]
}
db_ping() { sudo mariadb-admin ping --silent; }
swap_ok() {
  local used
  used=$(free | awk '/Swap/{print $3}')
  [ "${used:-0}" -lt 500000 ]
}
ssh_keyonly() {
  [ ! -x /usr/sbin/sshd ] || [ "$(sudo sshd -T | awk '/^passwordauthentication/{print $2}')" = "no" ]
}
fim_ok() { sudo /usr/local/bin/check_integrity.sh; }
friendly_error() { ! curl -s "${URL}/nonexistent" | grep -qi traceback; }
load_test() {
  for _ in $(seq 1 50); do
    curl -fsS "${URL}/" >/dev/null || return 1
  done
}

echo "=== MEMULAI HEALTH CHECK OTOMATIS ==="
check "nginx aktif" systemctl is-active --quiet nginx
check "mariadb aktif" systemctl is-active --quiet mariadb
check "webapp.service aktif" systemctl is-active --quiet webapp.service
check "Nginx Gateway merespons 200 OK" curl -fsS "${URL}/"
check "endpoint /health OK" curl -fsS "${URL}/health"
check "MariaDB merespons ping" db_ping
check "backend hanya di loopback" backend_loopback
check "database tidak terekspos publik" db_not_public
check "webapp berjalan non-root" webapp_nonroot
check "swap normal (kurang dari 500 MB)" swap_ok
check "SSH key-only (bila sshd terpasang)" ssh_keyonly
check "integritas file konfigurasi (FIM)" fim_ok
check "timer FIM aktif" systemctl is-active --quiet integrity-check.timer
check "tidak ada stack trace pada respons" friendly_error
check "smoke load 50 request" load_test

echo "Ringkasan: ${pass} lulus, ${fail} gagal"
[ "$fail" -eq 0 ]
