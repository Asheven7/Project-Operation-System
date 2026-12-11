# Bahan Tanya Jawab

**Mengapa RestartSec=1?**
Default lama 5 detik membuat MTTR pasti di atas 2 detik. Satu detik sudah cukup bagi proses lama untuk bersih, dan Python butuh sekitar 0,5 detik untuk naik. Risikonya, bila nilai terlalu kecil dan aplikasi crash saat start, terjadi restart loop. systemd membatasinya lewat StartLimitBurst/StartLimitIntervalSec.

**Mengapa Restart=always?**
`kill -9` membuat proses keluar karena sinyal. always memulihkan semua jenis keluar, termasuk exit code 0 yang tidak diinginkan.

**Mengapa Failed requests besar saat chaos?**
Selama backend mati (sekitar 1,5 detik), Nginx langsung membalas 502 dalam milidetik, sehingga ApacheBench dengan concurrency 50 menghabiskan ribuan request dalam jendela itu. Semuanya Non-2xx (jumlahnya sama dengan Failed), bukan timeout. Setelah pulih, request kembali 200.

**Mengapa ThreadingHTTPServer?**
HTTPServer biasa melayani satu request pada satu waktu. Dengan Threading, tiap request punya thread sendiri, sehingga tahan beban konkuren.

**Apa fungsi tuning sysctl?**
- vm.swappiness=10: kernel lebih jarang memakai swap, sehingga respons lebih stabil.
- net.core.somaxconn=1024: antrean koneksi listen lebih panjang saat lonjakan.
- net.ipv4.tcp_max_syn_backlog=2048: antrean SYN lebih panjang saat banyak koneksi baru.

**MTTR vs uptime?**
MTTR adalah waktu rata-rata pemulihan sejak layanan mati sampai sehat kembali. Uptime adalah persentase waktu layanan hidup.

**Mengapa backend dan DB hanya di 127.0.0.1?**
Mengurangi permukaan serangan: hanya Nginx (80) dan SSH yang bisa dijangkau dari luar.

**Mengapa skrip chaos tidak memakai set -e?**
Skrip harus tetap lanjut setelah `wait` atau `grep` yang bisa mengembalikan non-zero, agar semua bukti tetap tercetak.

**Batasan pengujian?**
Dijalankan di WSL2 (bukan VM produksi), satu mesin, ApacheBench dari host yang sama sehingga angka throughput tidak mewakili jaringan nyata.
