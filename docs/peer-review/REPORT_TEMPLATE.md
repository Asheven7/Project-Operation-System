# Laporan Peer Review: [Tim Auditor] terhadap [Tim Pengembang]

## 1. Identitas
| Peran | Kelompok | Anggota |
|---|---|---|
| Tim Pengembang (Auditee) | | |
| Tim Penguji (Auditor) | | |

## 2. Hasil Uji Replikasi
- Waktu eksekusi deploy.sh:
- Kendala atau intervensi manual:

## 3. Matriks Pemindaian Nmap
Lampirkan screenshot dan bandingkan dengan kebijakan zero-trust (hanya 22 dan 80/443 terbuka).

## 4. Hasil Uji Beban ApacheBench
| Metrik | Hasil | Target |
|---|---|---|
| Failed requests | | 0 |
| Requests per second | | lebih dari 500 |
| Time per request | | kurang dari 50 ms |
| Latency p99 | | |

## 5. Hasil Chaos Fault Injection
| Skenario | Hasil | Waktu pemulihan |
|---|---|---|
| Kill MariaDB | | |
| Tekanan disk | | |
| Kill webapp | | kurang dari 10 detik |

## 6. Temuan Vulnerability dan Bug
| No | Temuan | Keparahan | Bukti |
|---|---|---|---|

## 7. Rekomendasi Remidiasi
1. 
