# UK5 Multi-Tier Web App (Milestone 2)
Arsitektur Nginx -> Backend (systemd) -> MariaDB, dipasang otomatis oleh deploy.sh.


## Quick Start

1. cp env.example .env && chmod 0600 .env
2. ./deploy.sh

3. bash tests/health_check.sh

## Milestone 3: Network Isolation & Peer Testing
- Database dan backend hanya mendengarkan di 127.0.0.1; hanya port 80/443/22 yang boleh terbuka.
- Hardening otomatis (CIS Level 1) dan SSH key-only bila OpenSSH terpasang.
- File integrity monitoring (SHA-256 baseline dengan systemd timer) dan log rotation 30 hari.
- Pengujian: tests/health_check.sh, tests/chaos_test.sh, tests/peer_audit.sh.

- Laporan peer review ada di docs/peer-review/.


## Final: Clean VM Replication


Pada VM Ubuntu 24.04 yang masih kosong:


    git clone https://github.com/Asheven7/Project-Operation-System.git /tmp/tbp-deploy

    cd /tmp/tbp-deploy

    sudo ./scripts/deploy_all.sh --env=production

    ./tests/verify_health.sh --full


Kriteria: tanpa prompt, exit code 0, durasi kurang dari 5 menit.

Dokumentasi operasional lengkap ada di RUNBOOK.md.

