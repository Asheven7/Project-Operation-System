# Naskah Live Demo (15 menit)

Persiapan sebelum mulai: `sudo -v`, tiga terminal terbuka (A: perintah, B: `journalctl -u webapp -f`, C: cadangan), `/health` sudah sehat.

| Menit | Kegiatan | Perintah / bahan |
|---|---|---|
| 0-2 | Arsitektur 3 tier: Nginx (80) -> webapp (127.0.0.1:8000) -> MariaDB (127.0.0.1:3306). Hanya SSH dan Nginx yang terbuka. | slide / README |
| 2-5 | Deployment satu perintah dan idempotensi (tunjukkan hasil run 1 dan run 2 dari instance bersih). | `sudo ./scripts/deploy_all.sh --env=production` |
| 5-7 | Verifikasi kesehatan dan audit secret. | `./tests/verify_health.sh --full`, `bash tests/audit_secrets.sh` |
| 7-11 | Chaos: beban ApacheBench, `kill -9` backend, MTTR terukur. Jelaskan 502 selama outage. | `sudo -v && bash tests/live_chaos.sh` |
| 11-13 | Backup terenkripsi dan restore setelah data dihapus. | `sudo bash scripts/restore_db.sh` |
| 13-15 | Penutup dan tanya jawab. | `docs/QA.md` |

## Rencana cadangan
- Chaos gagal atau MTTR >= 2000 ms: ulangi sekali, lalu tampilkan `docs/bukti/live_chaos_run*.txt`.
- Layanan tidak naik: `sudo systemctl restart webapp`, lalu `curl -s http://127.0.0.1/health`.
- Waktu mepet: lewati menit 2-5 dan tunjukkan screenshot Gambar 3.6.

## Angka yang diucapkan
MTTR terukur 1567, 1640, 1475 ms (rata-rata sekitar 1561 ms, target < 2000 ms).
