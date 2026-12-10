#!/usr/bin/env bash
set -euo pipefail
IFS=$'\n\t'

TARGET="${1:?Pemakaian: peer_audit.sh <IP_TARGET> [PORT_HTTP]}"
PORT="${2:-80}"
OUT="docs/peer-review/$(date +%Y%m%d-%H%M%S)-${TARGET}"
mkdir -p "$OUT"

echo "[1/3] Nmap full TCP scan dan deteksi versi service"
nmap -p- -sV -T4 "$TARGET" -oN "$OUT/nmap.txt"

echo "[2/3] ApacheBench: 5000 request, concurrency 100"
ab -n 5000 -c 100 "http://${TARGET}:${PORT}/" | tee "$OUT/ab.txt" || true

echo "[3/3] Ringkasan otomatis"
{
  echo "Target: ${TARGET}"
  echo "--- Port terbuka ---"
  grep -E "^[0-9]+/tcp[[:space:]]+open" "$OUT/nmap.txt" || echo "Tidak ada port terbuka terdeteksi"
  echo "--- Metrik ApacheBench ---"
  grep -E "Failed requests|Requests per second|Time per request" "$OUT/ab.txt" || true
  grep -E "^ +(50|95|99)%" "$OUT/ab.txt" || true
  echo "--- Penilaian otomatis ---"
  if grep -qE "^(3306|5432|8000)/tcp[[:space:]]+open" "$OUT/nmap.txt"; then
    echo "CRITICAL/HIGH: port database atau backend terbuka ke publik"
  else
    echo "LULUS: port 3306, 5432, dan 8000 tidak terlihat"
  fi
  if grep -qE "Failed requests:[[:space:]]+0$" "$OUT/ab.txt"; then
    echo "LULUS: Failed requests 0"
  else
    echo "TEMUAN: terdapat failed requests"
  fi
} | tee "$OUT/ringkasan.txt"
