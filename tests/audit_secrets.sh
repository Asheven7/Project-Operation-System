#!/usr/bin/env bash

set -euo pipefail

IFS=$'\n\t'


fail=0


if git ls-files | grep -qx .env; then

  echo "[FAIL] File .env ter-commit ke Git"

  fail=1

else

  echo "[PASS] .env tidak ada di repositori"

fi

if git log --all --diff-filter=A --name-only --format= | grep -qx .env; then

  echo "[FAIL] .env pernah ter-commit pada riwayat Git"

  fail=1

else

  echo "[PASS] .env tidak pernah ter-commit"

fi


if git ls-files | grep -qE "(id_rsa|id_ed25519|[.]pem$)"; then

  echo "[FAIL] Terdapat file private key di repositori"

  fail=1

else

  echo "[PASS] Tidak ada file private key"

fi

if git grep -nIE "(PRIVATE KEY-----|DB_PASS=[A-Za-z0-9]{8,})" -- . ':(exclude)tests/audit_secrets.sh' >/dev/null; then

  echo "[FAIL] Ditemukan pola secret plaintext pada file terlacak"

  fail=1

else
  echo "[PASS] Tidak ada pola secret plaintext"

fi


if grep -q GANTI_DENGAN_PASSWORD_KUAT env.example; then

  echo "[PASS] env.example hanya berisi placeholder"

else

  echo "[FAIL] env.example tidak berisi placeholder password"

  fail=1

fi


[ "$fail" -eq 0 ]

