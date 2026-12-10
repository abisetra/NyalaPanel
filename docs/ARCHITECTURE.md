# ARCHITECTURE — NyalaPanel

Basis: fork `1Panel-dev/1Panel` branch `dev-v2`. Dokumen ini memetakan struktur upstream dan strategi perubahan agar tetap bisa mengikuti upstream.

## 1. Arsitektur upstream (fakta terverifikasi dari repo)

```
1Panel/
├── core/       # binary 1panel-core — konsol/API utama, auth, multi-node console
│   ├── app/    #   api/ auth/ dto/ model/ repo/ service/ task/
│   ├── cmd/server/main.go, web/assets  # frontend di-embed ke sini
│   ├── init/   #   app/ business/ cache/ db/ dir/ firewall/ hook/ kvm/
│   │           #   lang/ log/ migration/ router/ validator/ viper/
│   └── utils/xpack/   # STUB pemanggil modul Pro tertutup (tidak ada kodenya)
├── agent/      # binary 1panel-agent — eksekutor per-node (website, docker, file, cron)
│   ├── app/    #   api/ dto/ model/ provider/ repo/ service/ task/
│   └── utils/vm/helper/prepare.sh  # dipanggil Makefile sebelum build agent
├── frontend/   # Vue 3 + TypeScript + Vite + Tailwind (npm run build:pro)
├── scripts/openresty-modules/
└── Makefile    # build_frontend, build_{core,agent}_on_{linux,darwin}, build_all, build_on_local
```

- Pola layer per modul: `api → service → repo → model` (+ `dto` untuk request/response).
- Build: `CGO_ENABLED=0 -trimpath -ldflags '-s -w'`; dari macOS: `make build_on_local` (target linux/amd64).
- Lisensi source: GPL-3.0. Binary rilis resmi upstream ber-EULA berbeda (FIT2CLOUD Community License) — **kita build dari source, bukan redistribusi binary mereka**.

## 2. Strategi fork & merge

1. **Fork GitHub** `1Panel-dev/1Panel` → akun/repo NyalaPanel; branch kerja `main` (tracking `dev-v2`), remote `upstream` ditambahkan.
2. **Jangan rename Go module path** di `go.mod` (`github.com/1Panel-dev/1Panel/...`). Module path tidak harus sama dengan URL repo; mempertahankannya membuat merge upstream hampir bebas konflik. Yang di-rename: nama binary (`nyala-core`, `nyala-agent`), systemd unit, direktori install (`/opt/nyalapanel`), dan semua string UI.
3. **Branding terpusat**: string produk lewat i18n + satu file brand config frontend; logo/favicon aset. Hindari edit tersebar pada file upstream.
4. **Modul baru di direktori terpisah**: `agent/app/service/nyala_wp/`, `agent/app/service/nyala_waf/`, dst. + router registration minimal di file upstream (titik konflik kecil, terdokumentasi).
5. **Merge rutin** per rilis minor upstream (tag `v2.x`). Konflik yang diharapkan: Makefile, i18n, router registration, xpack stub. Selesaikan < 1 hari (NFR-07).

## 3. xpack replacement (fitur Pro → open source)

Upstream memanggil fitur Pro lewat stub `core/utils/xpack` (dan sepadannya di agent). Strategi:

| Langkah | Aksi |
|---|---|
| 1 | Inventarisasi semua titik panggil xpack saat M0 (grep `xpack`), catat di `docs/xpack-inventory.md` |
| 2 | Ganti stub dengan implementasi lokal ber-interface sama, di direktori `nyala_*` |
| 3 | Hapus semua gate lisensi/aktivasi; fitur selalu aktif |
| 4 | Fitur yang belum diimplementasi: sembunyikan dari UI (bukan tampilkan tombol "upgrade") |

Pemilihan teknologi:

- **WAF**: Coraza (Go, Apache-2.0) + OWASP CRS. Fase awal: reverse-proxy middleware per-situs di depan upstream app (pola `coraza-proxy-wasm`/custom Go proxy), bukan modul nginx native — memangkas risiko integrasi OpenResty. Evaluasi ulang setelah M3.
- **Uptime monitor**: goroutine probe di core (multi-node: probe dari agent), hasil ke SQLite, grafik reuse komponen frontend upstream.
- **Alert**: notifier interface → implementasi Telegram Bot API, SMTP, webhook. Kredensial di settings terenkripsi (pola upstream).
- **Anti-tamper**: fsnotify + manifest checksum; snapshot di direktori backup.
- **Virus scan**: panggil `clamscan`/`clamdscan` (ClamAV dari repo distro), jadwal via modul cron.
- **Multi-node**: buka gate; arsitektur core↔agent sudah ada.

## 4. WordPress Manager (arsitektur)

Docker-first (konsisten dengan app store 1Panel), bukan PHP native ala aaPanel:

```
[UI WP Manager] → core API → agent service nyala_wp
    ├── deploy: compose template (wordpress:phpX.Y-apache / mariadb) + vhost OpenResty + ACME
    ├── wp-cli: docker exec <wp-container> wp ... (image wordpress resmi menyertakan wp-cli? TIDAK —
    │           pakai sidecar wordpress:cli dengan volume yang sama)
    ├── clone: rsync/cp volumes + mysqldump → import → wp search-replace
    └── hardening: template wp-config + rule WAF per-situs
```

Catatan teknis: image `wordpress` resmi tidak memuat WP-CLI; gunakan image `wordpress:cli` sebagai sidecar dengan volume & network yang sama (pola standar). Detail: WORDPRESS-MANAGER.md.

## 5. Installer & distribusi

- `install.sh` buatan sendiri: cek distro → install Docker & deps → unduh binary dari GitHub Releases repo sendiri → systemd `nyala-core`/`nyala-agent` → init entrance path & admin → selesai.
- App store: fork repo `1Panel-dev/appstore` (open source) ke organisasi sendiri sebagai mirror default; URL katalog configurable (FR-APP-01).
- Tidak ada panggilan ke `resource.fit2cloud.com` / server lisensi upstream.

## 6. Keamanan desain

- Default bind localhost; akses via SSH tunnel/VPN (WireGuard/Tailscale). Ekspos publik = keputusan eksplisit user + wajib 2FA.
- Panel berjalan root (kebutuhan manajemen sistem) → semua handler memvalidasi input; operasi shell memakai argumen ter-quote, bukan string concat; path file dibatasi whitelist root.
- Secret (SSH host, SMTP, token Telegram, kredensial DB) terenkripsi at-rest mengikuti mekanisme upstream.

## 7. Catatan implementasi M0 (temuan nyata)

- **Nama internal konsisten `nyala`**: 142 file di-rename `1panel` → `nyala` (path, socket, nama service, prefix file DB). Hasil observasi: layout install = `<BASE_DIR>/nyala/db/core.db`, `<BASE_DIR>/nyala/conf/app.yaml`, socket `/etc/nyala/agent.sock`.
- **`BASE_DIR=/opt`**, BUKAN `/opt/nyala`. Kode melakukan `path.Join(BASE_DIR, "nyala/...")`; set `BASE_DIR=/opt/nyala` menghasilkan `/opt/nyala/nyala/db`.
- **CLI membaca kredensial dari `/usr/local/bin/nyalactl`** (52 referensi). Kunci wajib: `BASE_DIR`, `ORIGINAL_PORT`, `ORIGINAL_VERSION`, `ORIGINAL_USERNAME`, `ORIGINAL_PASSWORD`, `ORIGINAL_ENTRANCE`, `LANGUAGE`; opsional `PANEL_EDITION`, `CHANGE_USER_INFO`. Hilang salah satu = panic saat start (installer wajib menulis lengkap).
- **Login API tidak bisa diuji via curl**: password dikirim terenkripsi RSA dengan kunci publik panel (didekripsi server dengan `PASSWORD_PRIVATE_KEY`). Verifikasi login harus lewat UI.
- **Captcha aktif secara default** saat login pertama.
- **KVM helper**: `agent/utils/vm/helper/prepare.sh` mengunduh `1panel-kvm-{amd64,arm64}` dari CDN upstream (di-ignore git). Build agent gagal tanpa berkas ini. Kandidat penggantian di M1.
- **Aset frontend** di-embed ke `core/cmd/server/web/assets` (hasil `npm run build:pro`, di-ignore git) — build core tanpa build frontend akan gagal `pattern all:assets`.

## 8. Catatan installer (M1, teruji di Ubuntu 24.04.4 + server aaPanel aktif)

- `install.sh` membuat: `/opt/nyala/{db,conf,log,geo,tmp,backup,apps,scripts,uploads/theme}`, `/usr/local/bin/nyala-{core,agent}`, `/usr/local/bin/nyalactl` (mode 600), unit `nyala-core.service` + `nyala-agent.service` (agent lebih dulu, core Requires agent).
- **Entrance TANPA garis miring di depan**: router mendaftarkan `"/"+entrance`; nilai ber-prefix `/` menghasilkan route `//xxx` dan error "Security entrance information error" saat login.
- **`set -o pipefail` + `head -c` = SIGPIPE**: generator password memakai `tr </dev/urandom | head -c N` mematikan installer diam-diam. Pakai `openssl rand -base64 | tr -dc | cut -c1-N`.
- **Panel membuka port-nya sendiri di ufw** (rule berlabel `nyala-rule:<uuid>`) saat start. Setelah install, bind dikunci ke localhost dengan mengubah setting `BindAddress` (`127.0.0.1`) di `/opt/nyala/db/core.db` lalu restart core. Akses lewat SSH tunnel `ssh -N -L 8888:127.0.0.1:8888 root@server`.
- Lokasi DB: `/opt/nyala/db/*.db` (bukan `/opt/nyala/nyala/db`) dengan `BASE_DIR=/opt`.
- Konsumsi setelah install: core ~31 MB, agent ~59 MB RSS; `/opt/nyala` ~5 MB.
- Koeksistensi aaPanel: tidak menyentuh nginx/vhost/80-443. Jangan buat website di NyalaPanel untuk domain yang sudah dilayani aaPanel.

## 9. Aturan "jangan di-rebrand": nama artefak eksternal

Rename massal `1panel` → `nyala` TIDAK boleh menyentuh nama berkas/direktori yang merupakan **kontrak dengan server upstream**. Kasus nyata yang sempat merusak App Store (task `Failed: open /opt/nyala/resource/nyala.json: no such file or directory`):

| Harus tetap | Alasan |
|---|---|
| `apps.1panel.pro/<mode>/1panel.json.zip` | Nama paket di CDN upstream |
| `1panel.json.version.txt` | Berkas versi paket |
| `baseRemoteUrl .../<mode>/1panel` | Direktori aset app di CDN |
| `1panel.json` (di `resource/`) | Nama berkas di dalam zip paket |

Cek cepat setelah rebrand: `grep -rn "nyala\.json\|nyala\.zip\|nyala\.tar" --include=*.go .` harus kosong. Sinkron app sukses ditandai: `tags` dan `apps` di `/opt/nyala/db/agent.db` terisi (212 app / 17 tag saat uji) dan task `SyncAppStore` berstatus `Success`.
