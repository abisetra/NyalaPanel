# PRD — NyalaPanel

- **Versi dokumen**: 0.1 (draft awal)
- **Pemilik produk**: Abi Setra (Nyalanesia)
- **Status**: disetujui untuk fase dokumentasi; implementasi mulai M0

## 1. Latar belakang

aaPanel dan 1Panel adalah panel hosting Linux yang matang, tetapi mengunci fitur penting di balik edisi berbayar (WAF penuh, monitoring website, multi-node, alert, dsb.). Untuk kebutuhan mengelola server-server pribadi Nyalanesia (app Laravel, Node.js, WordPress), dibutuhkan panel yang:

1. Semua fiturnya terbuka — tidak ada license check, tidak ada fitur abu-abu di UI.
2. Punya fondasi matang — tidak menulis ulang installer, app store, dan manajemen OpenResty dari nol.
3. Punya WordPress Manager terintegrasi seperti aaPanel (deploy, clone/staging, plugin/theme, hardening).

**Keputusan strategis**: fork 1Panel v2 (GPL-3.0, Go + Vue), rebrand menjadi **NyalaPanel**, reimplementasi fitur Pro sebagai modul open source, tambah modul WordPress Manager.

## 2. Visi

> Satu panel open source, milik sendiri, untuk mengelola seluruh server Nyalanesia — website, container, database, keamanan, backup, dan WordPress — tanpa fitur yang terkunci.

## 3. Pengguna & konteks

- **Pengguna utama**: satu operator (Abi), akses via browser desktop; sesekali via HP (web responsive, bukan app native).
- **Server target**: VPS/bare-metal Linux milik sendiri, menjalankan stack Nyalanesia (Laravel + Filament, Node.js tanpa deps eksternal, SQLite/MySQL) dan situs WordPress.
- **Skala**: 1–5 node. Bukan produk multi-tenant, bukan SaaS.

## 4. Goals

| # | Goal | Ukuran sukses |
|---|---|---|
| G1 | Paritas penuh dengan 1Panel OSS v2 | Semua modul OSS upstream berfungsi pasca-rebrand (checklist di REQUIREMENTS) |
| G2 | Fitur "Pro" terbuka | WAF penuh, uptime monitor, alert, anti-tamper, virus scan, branding — berfungsi tanpa lisensi |
| G3 | WordPress Manager | Deploy WP baru + SSL < 5 menit dari UI; clone ke staging < 3 menit; kelola plugin/theme tanpa SSH |
| G4 | Rebrand bersih | Tidak ada string "1Panel"/"FIT2CLOUD" yang terlihat pengguna; atribusi GPL tetap ada di LICENSE/NOTICE |
| G5 | Tetap bisa mengikuti upstream | Merge upstream dev-v2 selesai < 1 hari kerja per rilis minor |

## 5. Scope fitur

### 5.1 Dipertahankan dari upstream (paritas OSS)

Dashboard & monitoring sistem (CPU/RAM/disk/network/GPU), manajemen website (OpenResty, runtime PHP, reverse proxy), sertifikat SSL (Let's Encrypt/ACME, upload manual), database (MySQL/MariaDB/PostgreSQL/Redis via container), Docker (container/compose/image/volume/network), App Store (one-click apps), file manager, web terminal/SSH, cron job, backup/restore (local + S3-compatible), firewall & fail2ban, log audit, manajemen proses, KVM/virtual machine, AI management (Ollama/OpenClaw) — tanpa batas jumlah instance.

### 5.2 Reimplementasi fitur Pro (kode baru, open source)

| Modul | Pengganti xpack | Catatan |
|---|---|---|
| WAF penuh | Engine **Coraza** (OWASP, Apache-2.0) + CRS ruleset | UI rule editor, mode block/detection-only, log serangan |
| Website monitoring | Probe uptime + laporan (response time, status code, sertifikat expiry) | Data di SQLite, grafik di frontend |
| Alert | **Telegram Bot API** + email (SMTP) + webhook | Pengganti SMS/WeChat/DingTalk berbayar |
| Anti-tamper | Watcher checksum file website (fsnotify) + alert + auto-restore dari snapshot | Scope: direktori yang dipilih user |
| Virus scan terjadwal | **ClamAV** (clamscan/clamd) | Jadwal via modul cron yang sudah ada |
| Multi-node | Arsitektur core↔agent upstream sudah mendukung; buka penuh tanpa gate lisensi | Termasuk transfer file antar-node |
| Custom branding | Logo, nama, warna tema dari settings | Sudah menjadi identitas default NyalaPanel |

### 5.3 Baru: WordPress Manager

Spesifikasi lengkap: [WORDPRESS-MANAGER.md](WORDPRESS-MANAGER.md). Ringkas: deploy 1-klik (Docker-first), dashboard semua situs WP, WP-CLI terintegrasi, manajemen plugin/theme/core update, staging/clone dengan search-replace, backup/restore per-situs, hardening (wp-config protect, disable file edit, XML-RPC control, login protection via WAF).

### 5.4 Non-goals (eksplisit TIDAK dikerjakan)

- App mobile native iOS/Android.
- White-label untuk dijual ke pihak ketiga / sistem lisensi berbayar apa pun.
- Dukungan Windows server, cPanel-import, mail server, DNS server, FTP server (di luar kebutuhan).
- Menulis ulang app store dari nol — pakai repo appstore upstream (open source) dengan opsi mirror sendiri.
- Paritas dengan fitur Enterprise yang tidak relevan (AI Gateway komersial, priority support).

## 6. Asumsi & dependensi

- Kode fitur Pro upstream **tidak tersedia publik** (xpack = stub). Semua fitur 5.2 ditulis baru — bukan membongkar binary.
- Lisensi GPL-3.0 mengikat seluruh fork; lihat [REBRAND-LEGAL.md](REBRAND-LEGAL.md).
- App store & script installer upstream menunjuk CDN FIT2CLOUD; perlu diganti ke sumber sendiri/mirror (M0).
- Server target utama: **Ubuntu Server 24.04** (dikonfirmasi user). Debian 12 sebagai uji sekunder bila sempat; distro lain non-goal fase awal.

## 7. Risiko & mitigasi

| Risiko | Dampak | Mitigasi |
|---|---|---|
| Merge upstream makin sulit karena perubahan menyebar | G5 gagal | Branding via layer terpisah (i18n + config), bukan edit tersebar; modul baru di direktori terpisah; merge rutin per rilis minor |
| WAF Coraza sulit diintegrasikan ke OpenResty | G2 mundur | Fase awal: Coraza sebagai reverse-proxy middleware di depan situs yang dipilih (bukan modul nginx native); evaluasi coraza-spoa/coraza-proxy-wasm kemudian |
| Panel berjalan sebagai root → bug keamanan fatal | Server kompromi | Panel default bind localhost/VPN; 2FA; audit log; semua input tervalidasi; jangan ekspos port panel ke publik |
| Ketergantungan resource upstream (CDN, appstore) berubah | Install putus | Mirror appstore & script ke repo/CDN sendiri sejak M0 |
| Scope membengkak (paritas penuh = besar) | Proyek mandek | Roadmap ber-milestone dengan exit criteria; MVP pribadi dulu (M1–M2), sisanya menyusul |

## 8. Kriteria rilis pertama (v0.1 "NyalaPanel pribadi")

1. Ter-install di satu server Ubuntu/Debian milik sendiri via installer buatan sendiri.
2. Semua modul 5.1 lolos checklist fungsional dasar.
3. WordPress Manager: deploy + clone + backup berfungsi end-to-end.
4. WAF mode detection-only + alert Telegram berfungsi.
5. Tidak ada license check / fitur terkunci di seluruh UI.
