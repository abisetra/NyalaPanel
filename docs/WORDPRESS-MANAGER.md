# WORDPRESS-MANAGER — Spesifikasi Modul

Paritas dengan WordPress toolkit aaPanel, di atas arsitektur Docker 1Panel. Requirement ID: FR-WP-01..09 (REQUIREMENTS.md).

## 1. Model deployment (Docker-first)

Satu situs WP = satu compose project:

```yaml
services:
  wordpress:
    image: wordpress:${PHP_VARIANT}   # mis. php8.3-apache
    volumes: [wp_data:/var/www/html]
    environment: WORDPRESS_DB_* ...
  db:
    image: mariadb:11
    volumes: [db_data:/var/lib/mysql]
  cli:
    image: wordpress:cli-php8.3       # sidecar WP-CLI, volume & network sama
    profiles: [tools]                 # hanya dijalankan saat aksi CLI
volumes: { wp_data: {}, db_data: {} }
```

- Vhost OpenResty di host → reverse proxy ke port container; SSL via modul ACME yang sudah ada (FR-WEB-03).
- Alasan Docker-first vs PHP native ala aaPanel: konsisten dengan app store & isolasi upstream; tidak perlu compile PHP multi-versi di host.
- Varian PHP dipilih saat deploy (dropdown dari tag image resmi); upgrade PHP = ganti tag + recreate (dengan backup otomatis).

## 2. Fitur

### 2.1 Deploy 1-klik (FR-WP-01)
Form: domain, judul situs, admin user (password auto-generate kuat, ditampilkan sekali), versi PHP, versi WP (default latest), locale (id_ID/en_US), prefix tabel acak.
Alur: validasi DNS domain → buat compose → tunggu healthy → `wp core install` → buat vhost + ACME → hardening default (§2.6) → entri dashboard.
Target: < 5 menit end-to-end.

### 2.2 Dashboard situs (FR-WP-02)
Tabel semua situs WP: domain, versi core, PHP, jumlah update (core/plugin/theme), status WAF, backup terakhir, ukuran disk. Refresh via `wp core version` / `wp plugin list --format=json` (cache, bukan per-request).

### 2.3 WP-CLI (FR-WP-03)
- Command palette: jalankan perintah `wp` arbitrary (allowlist subcommand default; mode bebas dengan konfirmasi).
- Aksi terstruktur (tombol): search-replace, cache flush, rewrite flush, db optimize/repair, user create/reset-password, maintenance mode.
- Eksekusi: `docker compose run --rm cli wp ...`; output streaming ke UI.

### 2.4 Plugin & theme (FR-WP-04)
List (status, versi, update tersedia) dari `wp plugin list --format=json`; install dari wordpress.org atau upload zip; activate/deactivate/delete; update individual & bulk. Operasi destruktif → konfirmasi + pre-backup opsional.

### 2.5 Update core (FR-WP-05)
Cek `wp core check-update` → backup otomatis (files+DB) → `wp core update` + `wp core update-db` → verifikasi health (HTTP 200 homepage + `wp core verify-checksums`) → bila gagal: rollback dari backup.

### 2.6 Hardening (FR-WP-08)
Toggle per-situs, diterapkan via wp-config extra + rule WAF + vhost:
- `DISALLOW_FILE_EDIT` (default on), `DISALLOW_FILE_MODS` (opsional).
- Proteksi `wp-config.php`, `.git`, `xmlrpc.php` (block/allow), `wp-login.php` rate-limit (rule Coraza).
- Force SSL admin (`FORCE_SSL_ADMIN`), prefix tabel acak saat deploy, disable directory listing.
- Cek permission file & laporan "security score" sederhana di dashboard.

### 2.7 Backup & restore (FR-WP-07)
- Backup = arsip `wp_data` + `mysqldump` + manifest (versi WP/PHP, domain, checksum). Terjadwal via CRON, retensi, tujuan mengikuti FR-BKP-02.
- Restore ke situs asli atau situs baru (domain baru → otomatis search-replace).

### 2.8 Clone / staging (FR-WP-06)
- Clone: compose project baru (subdomain staging) + salin volume + dump/import DB + `wp search-replace 'prod.example' 'staging.example' --all-tables --precise` + SSL staging + `X-Robots-Tag: noindex` & basic-auth opsional.
- Push staging→production (FR-WP-09, fase lanjut): konfirmasi ganda, backup kedua sisi, maintenance mode production selama swap, search-replace balik, verifikasi health.
- Target clone < 3 menit untuk situs ≤ 2 GB.

## 3. Integrasi kode

- Service: `agent/app/service/nyala_wp/` (+ api/dto mengikuti pola layer upstream).
- Reuse: modul website (vhost/SSL), app store (compose), cron (jadwal backup), WAF (rule login).
- Metadata situs WP disimpan di tabel SQLite baru (`nyala_wp_sites`), bukan mengubah skema upstream (migration additive — aman saat merge).

## 4. Edge cases wajib ditangani

| Kasus | Perilaku |
|---|---|
| DNS belum mengarah ke server saat deploy | Peringatan, boleh lanjut; ACME retry terjadwal |
| ACME gagal (rate limit) | Situs tetap jalan HTTP, status sertifikat "pending", retry backoff |
| Plugin nulled/berbayar | Install zip manual didukung; tidak ada integrasi marketplace berbayar |
| Multisite WP | Di luar scope v0.1 (non-goal sementara); deteksi & tandai "unsupported" di dashboard |
| Disk penuh saat clone | Pre-check ukuran vs free space; batalkan sebelum menyentuh produksi |
| Container CLI gagal start | Aksi CLI report error jelas, bukan hang; timeout eksekusi |
