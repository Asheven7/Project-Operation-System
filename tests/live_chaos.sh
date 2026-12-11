#!/usr/bin/env bash
set -uo pipefail
URL="${1:-http://127.0.0.1}"
LOG=/tmp/live_chaos_ab.txt
TIMEOUT_S=30

echo "[1/5] Memulai beban ApacheBench di latar belakang (20000 request, concurrency 50)"
ab -n 20000 -c 50 "${URL}/" > "$LOG" 2>&1 &
AB_PID=$!
sleep 2

echo "[2/5] Penguji mematikan paksa backend"
PID="$(pgrep -f /var/www/webapp/app.py | head -n 1 || true)"
if [ -z "$PID" ]; then
  echo "[ERROR] Proses backend tidak ditemukan" >&2
  kill "$AB_PID" 2>/dev/null || true
  exit 1
fi
START_NS="$(date +%s%N)"
sudo kill -9 "$PID"

echo "[3/5] Menunggu pemulihan layanan"
LOOPS=0
until [ "$(curl -s -o /dev/null -w '%{http_code}' "${URL}/health")" = "200" ]; do
  sleep 0.1
  LOOPS=$((LOOPS + 1))
  if [ "$LOOPS" -ge $((TIMEOUT_S * 10)) ]; then
    echo "[FAIL] Layanan tidak pulih dalam ${TIMEOUT_S} detik" >&2
    exit 1
  fi
done
END_NS="$(date +%s%N)"
MTTR_MS=$(( (END_NS - START_NS) / 1000000 ))
echo "MTTR: ${MTTR_MS} ms (PID lama ${PID}, PID baru $(systemctl show -p MainPID --value webapp.service))"

echo "[4/5] Bukti auto-restart dan audit trail"
systemctl status webapp.service --no-pager | head -n 12
sudo journalctl -u webapp.service --since "1 min ago" -n 5 --no-pager

echo "[5/5] Menunggu ApacheBench selesai"
wait "$AB_PID" || true
grep -E "Failed requests|Non-2xx responses|Requests per second|Time per request" "$LOG" || true

if [ "$MTTR_MS" -lt 2000 ]; then
  echo "[PASS] MTTR kurang dari 2 detik"
else
  echo "[FAIL] MTTR melebihi 2 detik" >&2
  exit 1
fi
