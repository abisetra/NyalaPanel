# AGENTS.md — Panduan AI coding agent untuk NyalaPanel

Baca ini sebelum menyentuh kode. Dokumen requirement: `docs/PRD.md`, `docs/REQUIREMENTS.md` (FR/NFR ber-ID), `docs/ARCHITECTURE.md`, `docs/ROADMAP.md`, `docs/WORDPRESS-MANAGER.md`, `docs/REBRAND-LEGAL.md`.

## Konteks proyek

NyalaPanel = fork `1Panel-dev/1Panel` (branch `dev-v2`, GPL-3.0) yang di-rebrand, semua fitur Pro ditulis ulang sebagai open source, plus WordPress Manager. Untuk penggunaan pribadi di server Nyalanesia (Ubuntu/Debian). Bahasa komunikasi & dokumen: **Bahasa Indonesia**; kode, komentar, dan commit message: English (ikuti upstream).

Saat fase dokumentasi (sebelum M0 selesai), repo ini hanya berisi dokumen. Struktur kode di bawah berlaku setelah fork.

## Struktur repo (pasca-fork)

```
core/    binary nyala-core  — konsol/API, auth, multi-node (Go)
agent/   binary nyala-agent — eksekutor per-node: website, docker, file, cron (Go)
frontend/  Vue 3 + TS + Vite + Tailwind
docs/    SEMUA dokumen requirement & desain — update bersama kode
```

Pola layer upstream per modul: `app/api → app/service → app/repo → app/model` (+ `app/dto`). Ikuti pola ini; jangan bikin arsitektur tandingan.

## Build & run

```bash
make build_frontend          # cd frontend && npm install && npm run build:pro
make build_on_local          # dari macOS: frontend + cross-compile linux/amd64 (CGO_ENABLED=0)
make build_all               # di Linux: frontend + core + agent
```

- Build agent menjalankan `agent/utils/vm/helper/prepare.sh` dulu — jangan di-skip.
- Frontend di-embed ke `core/cmd/server/web/assets` — build frontend SEBELUM build core.
- Uji runtime butuh Linux (container/VM/server); binary tidak jalan di macOS. Jangan klaim "teruji" tanpa menjalankannya di Linux nyata.
- Dev frontend: `cd frontend && npm run dev` (proxy ke core sesuai `.env.development`).

## Aturan keras

1. **GPL**: jangan hapus header copyright/lisensi upstream. File yang diubah signifikan: tambah catatan modifikasi. Distribusi tetap GPL-3.0 (docs/REBRAND-LEGAL.md).
2. **Jangan rename Go module path** di go.mod — disengaja untuk merge upstream (ARCHITECTURE §2). Rename hanya nama binary/unit/direktori/UI.
3. **Branding terpusat**: string produk lewat i18n + brand config frontend. Jangan edit string "1Panel" secara tersebar di file upstream.
4. **Modul baru** (WP manager, WAF, monitor, alert) di direktori terpisah `nyala_*`; sentuhan ke file upstream seminimal mungkin (registrasi router/migration) dan dicatat di `docs/upstream-touchpoints.md`.
5. **Jangan pernah** reintroduce license check, activation gate, atau telemetri keluar. Fitur belum jadi → sembunyikan dari UI, bukan tombol "upgrade".
6. **Jangan panggil** `resource.fit2cloud.com` atau endpoint lisensi/update upstream. Appstore & update dari mirror sendiri.
7. Panel berjalan **root**: validasi semua input; perintah shell pakai argumen terpisah/ter-quote, bukan concat string; path file whitelist; operasi config sistem = validasi + rollback (NFR-08).
8. Migration DB **additive** (tabel/kolom baru `nyala_*`), jangan ubah skema upstream — merge safety.
9. Setiap perubahan yang menutup FR: centang checklist terkait di docs/ROADMAP.md dan sebut FR-ID di commit message (mis. `feat(wp): one-click deploy (FR-WP-01)`).

## Jebakan yang diketahui

- `npm run build:pro` (bukan `build`) yang dipakai Makefile — cek script package.json sebelum mengubah pipeline.
- Image Docker `wordpress` resmi TIDAK memuat WP-CLI; gunakan sidecar `wordpress:cli` dengan volume+network sama.
- `wp search-replace` wajib `--all-tables --precise` untuk data serialized PHP.
- ACME Let's Encrypt punya rate limit — jangan retry tanpa backoff saat testing; pakai staging CA dulu.
- Coraza fase awal = reverse-proxy middleware per-situs, BUKAN modul nginx native (ARCHITECTURE §3).
- Merge upstream: konflik yang wajar hanya Makefile, i18n, router registration, xpack stub. Konflik di luar itu = sinyal perubahan kita terlalu menyebar; refactor ke layer terpisah.

## Definisi selesai

Sebuah task selesai hanya jika: kode dibuild sukses, dijalankan di Linux uji, perilaku diverifikasi terhadap FR terkait, dan checklist docs diperbarui. Laporan ke user: apa yang berubah, apa yang terverifikasi (dengan bukti output), apa yang belum.
