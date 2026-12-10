# REQUIREMENTS — NyalaPanel

Requirement ber-ID. Semua FR berstatus **wajib untuk paritas** kecuali ditandai `(fase lanjut)`. Referensi silang: PRD §5, ROADMAP per milestone.

## 1. Fungsional (FR)

### AUTH — Autentikasi & akun
- FR-AUTH-01: Login username/password, hash bcrypt/argon2 (ikuti upstream).
- FR-AUTH-02: 2FA TOTP wajib dapat diaktifkan; direkomendasikan default-on saat instalasi.
- FR-AUTH-03: Session timeout configurable; brute-force lockout.
- FR-AUTH-04: Entrance path rahasia (URL prefix acak) seperti upstream; panel default bind `127.0.0.1`/interface VPN, bukan `0.0.0.0`.
- FR-AUTH-05: Tidak ada license check, aktivasi, atau telemetri ke server pihak ketiga.

### DASH — Dashboard & monitoring sistem
- FR-DASH-01: CPU, RAM, disk, network, load real-time (WebSocket), riwayat grafik.
- FR-DASH-02: Ringkasan jumlah website/container/database/cron + status.
- FR-DASH-03: GPU monitoring bila ada (ikuti upstream). `(fase lanjut)`

### WEB — Manajemen website
- FR-WEB-01: Buat situs: static, reverse proxy (Node/Laravel), runtime PHP (container), WordPress (lihat FR-WP).
- FR-WEB-02: Kelola vhost OpenResty: domain, alias, redirect, rewrite, header, gzip/brotli, cache.
- FR-WEB-03: SSL otomatis ACME (HTTP-01 & DNS-01), auto-renew, upload sertifikat manual, force-HTTPS.
- FR-WEB-04: Log akses/error per situs, tail real-time.
- FR-WEB-05: Validasi config sebelum reload (`nginx -t` equivalent); rollback bila gagal.

### DB — Database
- FR-DB-01: Deploy MySQL/MariaDB/PostgreSQL/Redis via app store/container.
- FR-DB-02: CRUD database & user, grant, reset password, backup/restore per database.
- FR-DB-03: Web-based query ringan atau tautan ke adminer/phpMyAdmin container. `(fase lanjut)`

### DOCKER — Container
- FR-DOCKER-01: CRUD container (start/stop/restart/remove, logs, stats, exec).
- FR-DOCKER-02: Compose project: create/edit/up/down, template.
- FR-DOCKER-03: Image (pull/build/prune), volume, network, registry.

### APP — App Store
- FR-APP-01: Katalog app dari repo appstore open source (default: mirror NyalaPanel; fallback upstream).
- FR-APP-02: Install/uninstall/upgrade app satu klik, parameter via form.
- FR-APP-03: Tidak ada app yang dikunci berbayar; batas jumlah instance AI agent dihapus.

### FILE — File manager
- FR-FILE-01: Browse, upload/download (multi-file, drag-drop), edit teks (editor kode), rename, copy/move, delete→recycle bin, chmod/chown, kompres/ekstrak.
- FR-FILE-02: Path traversal mustahil; operasi dibatasi root yang diizinkan + izin user panel.

### TERM — Terminal & SSH
- FR-TERM-01: Web terminal (pty over WebSocket) dengan autentikasi panel.
- FR-TERM-02: Manajemen host SSH tersimpan (kredensial terenkripsi at-rest).

### CRON — Tugas terjadwal
- FR-CRON-01: Cron job: shell, backup situs/DB, potong log, request URL; riwayat eksekusi + log.

### BKP — Backup & restore
- FR-BKP-01: Backup website (files+DB), database, direktori; terjadwal; retensi.
- FR-BKP-02: Tujuan: lokal, S3-compatible (termasuk R2/B2), SFTP. `(SFTP: fase lanjut)`
- FR-BKP-03: Restore penuh & selektif; verifikasi integritas arsip.

### SEC — Keamanan server & WAF
- FR-SEC-01: Firewall port (ufw/firewalld), fail2ban jail, SSH hardening toggle.
- FR-SEC-02: WAF penuh berbasis **Coraza + OWASP CRS**: per-situs on/off, mode detection-only/block, paranoia level, rule exclusion editor, log serangan dengan detail request. (Reimplementasi; bukan kode xpack.)
- FR-SEC-03: Anti-tamper: watch direktori terpilih (checksum/fsnotify), alert, opsi auto-restore dari snapshot. `(fase lanjut)`
- FR-SEC-04: Virus scan terjadwal via ClamAV; laporan & karantina. `(fase lanjut)`
- FR-SEC-05: Audit log semua aksi panel (siapa, kapan, apa).

### MON — Website monitoring & alert
- FR-MON-01: Probe uptime per situs (interval configurable): status, response time, expiry sertifikat; riwayat + grafik.
- FR-MON-02: Laporan availability harian/bulanan. `(fase lanjut)`
- FR-MON-03: Kanal alert: **Telegram**, email SMTP, webhook generik; routing per-event (down/up, disk penuh, backup gagal, WAF hit tinggi, virus terdeteksi).
- FR-MON-04: Ambang alert resource server (CPU/RAM/disk).

### NODE — Multi-node
- FR-NODE-01: Konsol multi-node penuh tanpa gate lisensi (arsitektur core↔agent upstream). `(fase lanjut)`
- FR-NODE-02: Transfer file antar-node. `(fase lanjut)`

### WP — WordPress Manager
Detail: [WORDPRESS-MANAGER.md](WORDPRESS-MANAGER.md).
- FR-WP-01: Deploy WP 1-klik: domain + SSL + container WP (pilihan versi PHP) + MariaDB + kredensial admin otomatis.
- FR-WP-02: Dashboard seluruh situs WP: versi core, jumlah update tertunda, status backup & WAF.
- FR-WP-03: WP-CLI terintegrasi dari UI (command palette + aksi terstruktur).
- FR-WP-04: Plugin & theme: list/install/activate/deactivate/update/delete (bulk update).
- FR-WP-05: Update core WP dengan pre-backup otomatis + rollback bila gagal.
- FR-WP-06: Clone/staging: salin files+DB, `wp search-replace` domain, SSL staging, proteksi staging dari indexing.
- FR-WP-07: Backup/restore per-situs (files+DB) terjadwal; restore ke situs baru.
- FR-WP-08: Hardening toggle: DISALLOW_FILE_EDIT, proteksi wp-config/wp-login, XML-RPC on/off, limit login via rule WAF, force SSL admin.
- FR-WP-09: Push staging→production dengan konfirmasi + backup otomatis kedua sisi. `(fase lanjut)`

### BRAND — Identitas & pengaturan
- FR-BRAND-01: Semua nama produk, logo, favicon, judul, email template = NyalaPanel; dapat dikustomisasi dari settings.
- FR-BRAND-02: i18n: Bahasa Indonesia + English (ID dibuat baru; upstream zh/en dipertahankan sebagai basis terjemahan).
- FR-BRAND-03: Halaman "Tentang" memuat atribusi GPL & tautan upstream (kewajiban lisensi).

### UPD — Instalasi & update
- FR-UPD-01: Installer shell buatan sendiri (`install.sh`): deps, binary, systemd unit, direktori data; tidak memanggil CDN FIT2CLOUD.
- FR-UPD-02: Update panel dari rilis GitHub repo sendiri; rollback versi sebelumnya.
- FR-UPD-03: Uninstall bersih dengan opsi pertahankan data website.

## 2. Non-fungsional (NFR)

- NFR-01 **Lisensi**: seluruh distribusi GPL-3.0; NOTICE + atribusi upstream dipertahankan (lihat REBRAND-LEGAL).
- NFR-02 **Platform**: Linux amd64 & arm64; **target utama terkonfirmasi: Ubuntu Server 24.04**. Debian 12 diuji sekunder; Rocky/Alma `(fase lanjut)`.
- NFR-03 **Build**: `CGO_ENABLED=0`, cross-compile dari macOS (pola Makefile upstream); frontend embed ke binary core.
- NFR-04 **Performa**: idle agent < 150 MB RSS; dashboard update ≤ 2 s; UI usable di koneksi 3G.
- NFR-05 **Keamanan**: panel tidak terekspos publik secara default; semua secret terenkripsi at-rest; tidak ada panggilan keluar kecuali yang dikonfigurasi user (ACME, appstore mirror, kanal alert).
- NFR-06 **Data**: SQLite (pola upstream); migration skema kompatibel saat merge upstream.
- NFR-07 **Maintainability**: perubahan branding terpusat (i18n/brand config); modul baru di direktori terpisah agar merge upstream < 1 hari/rilis minor.
- NFR-08 **Reliabilitas**: setiap operasi yang menulis config sistem punya validasi + rollback; backup sebelum operasi destruktif.
- NFR-09 **Auditabilitas**: semua FR punya minimal satu cara verifikasi manual terdokumentasi (checklist QA per milestone).
