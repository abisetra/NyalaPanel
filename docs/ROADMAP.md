# ROADMAP — NyalaPanel

Milestone berurutan; tiap milestone punya **exit criteria** yang harus terverifikasi (bukan "selesai dikoding"). Estimasi kasar dalam sesi kerja agent, bukan hari kalender.

## M0 — Fork, rebrand, build hijau
**Tujuan**: repo NyalaPanel yang bisa dibuild dan dijalankan, identitas bersih.
- [x] Fork `1Panel-dev/1Panel` (dev-v2) → `abisetra/NyalaPanel`; remote `upstream` ditambahkan.
- [x] Inventarisasi xpack: `docs/xpack-inventory.md` (78 file, 374 baris; stub bukan kode Pro).
- [x] Rename binary → `nyala-core`/`nyala-agent` (Makefile). Direktori install `/opt/nyalapanel` menyusul di installer.
- [x] Branding dasar: `PanelName` default `NyalaPanel`, seluruh i18n frontend+backend (12 file) "1Panel"→"NyalaPanel", logo SVG baru, footer + tautan default ke repo sendiri, NOTICE.
- [~] URL resource FIT2CLOUD: kini dapat dialihkan via env `NYALA_REPO_URL` / `NYALA_RESOURCE_URL` / `NYALA_APPSTORE_URL`; default masih CDN upstream sampai mirror dibuat (M1).
- [x] Telemetri keluar (`community.fit2cloud.com`) dimatikan permanen.
- [ ] `make build_on_local` sukses dari macOS; frontend embed. **(verifikasi berjalan)**
- **Exit**: binary jalan di container/VM Linux uji, login berfungsi, tidak ada string "1Panel" terlihat pengguna kecuali atribusi legal.

## M1 — Paritas OSS terverifikasi + installer
**Tujuan**: panel layak dipakai harian di satu server pribadi.
- [ ] `install.sh` sendiri + systemd unit + uninstall.
- [ ] Checklist QA modul OSS: WEB (termasuk ACME), DB, DOCKER, APP, FILE, TERM, CRON, BKP, SEC dasar, DASH.
- [ ] i18n Bahasa Indonesia untuk alur utama.
- [ ] Deploy nyata: satu app Node (TKA Kutim) + satu app Laravel via reverse proxy + SSL.
- **Exit**: FR-UPD-01..03, FR-WEB-01..05, FR-DOCKER, FR-FILE, FR-TERM, FR-CRON, FR-BKP-01 lolos uji manual di server nyata. (~4–8 sesi)

## M2 — WordPress Manager
**Tujuan**: parity aaPanel WP toolkit untuk kebutuhan pribadi.
- [ ] Deploy 1-klik (compose WP+MariaDB, sidecar wp-cli, vhost+SSL).
- [ ] Dashboard situs WP; plugin/theme/core management; backup/restore per-situs.
- [ ] Clone→staging + search-replace; hardening toggle.
- **Exit**: FR-WP-01..08 teruji end-to-end: deploy < 5 menit, clone < 3 menit (G3). (~4–6 sesi)

## M3 — Fitur Pro terbuka: WAF + monitoring + alert
- [ ] Coraza+CRS per-situs (detection-only dulu, lalu block), log serangan UI.
- [ ] Uptime probe + riwayat + expiry SSL.
- [ ] Alert Telegram/SMTP/webhook + ambang resource.
- **Exit**: FR-SEC-02, FR-MON-01/03/04 teruji; uji serang dummy (SQLi/XSS) terdeteksi & terblokir; alert diterima di Telegram. (~4–8 sesi)

## M4 — Keamanan lanjutan & multi-node
- [ ] Anti-tamper (fsnotify+snapshot), ClamAV terjadwal.
- [ ] Multi-node penuh tanpa gate; transfer file antar-node.
- [ ] FR-WP-09 push staging→production; laporan availability.
- **Exit**: FR-SEC-03/04, FR-NODE-01/02, FR-MON-02 teruji minimal 2 node. (fase lanjut)

## M5 — Rilis v0.1 & keberlanjutan
- [ ] GitHub Release binary amd64+arm64, checksum, changelog.
- [ ] Merge upstream v2.x pertama selesai < 1 hari (bukti G5/NFR-07).
- [ ] Dokumentasi pengguna (install, backup, restore, troubleshooting).
- **Exit**: kriteria rilis PRD §8 terpenuhi seluruhnya.

## Aturan main
- Urutan boleh digeser sesuai kebutuhan server nyata, tapi exit criteria tidak boleh dilompati.
- Setiap milestone tutup dengan update checklist di dokumen ini + tag git.
- Fitur yang belum jadi: sembunyikan dari UI, jangan tampilkan tombol terkunci.
