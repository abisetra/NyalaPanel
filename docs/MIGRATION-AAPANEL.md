# MIGRASI: aaPanel → NyalaPanel (server 43.159.59.72)

Catatan eksekusi nyata, 10 Desember 2026. Server produksi: Ubuntu 24.04.4, 2 vCPU, 8 GB RAM, Docker aktif.

## Kondisi awal

- aaPanel/BT-Panel aktif; nginx milik aaPanel (`/www/server/nginx/sbin/nginx`) melayani 10 domain.
- MariaDB 10.11 (aaPanel), PHP 8.4 (php-fpm-84), 14 container Docker (omni, waha, nyala-api, setra-app, website-literasi, dll).
- Port: 80/443 (nginx), 888 (panel BT), 8888 (NyalaPanel, localhost), 3306 (MariaDB).

## Peta situs → upstream

| Domain | Tipe | Upstream |
|---|---|---|
| privatesetra.net, www | PHP 8.4 | `/www/wwwroot/privatesetra.net/public` |
| dev.privatesetra.net | PHP 8.4 | `/www/wwwroot/dev.privatesetra.net/public` |
| staging.privatesetra.net | PHP 8.4 | `/www/wwwroot/staging.privatesetra.net/public` |
| omni.privatesetra.net | proxy | 127.0.0.1:3000 |
| waha.privatesetra.net | proxy | 127.0.0.1:3160 |
| setra.ai.id | proxy | 127.0.0.1:3200 |
| workspace.nyalanesia.id | proxy | 127.0.0.1:5373 |
| project28.tech (*.project28.tech) | proxy | 127.0.0.1:8090 |
| 9router.privatesetra.net | proxy HTTP | 127.0.0.1:20128 |
| hermes (internal) | proxy | 127.0.0.1:8780 |

## Backup sebelum perubahan

`/root/backup-aapanel-<ts>/`: `panel-data/` (database panel + cron), `vhost/`, `ssl/`, `etc/` (nginx conf), `dbs/*.sql.gz` (3 DB), `wwwroot/wwwroot.tar.gz` (54 MB). Kredensial MySQL root dibaca dari `default.db` → `/root/.my.cnf` (mode 600).

## Langkah yang dieksekusi

1. **Pindahkan konfigurasi nginx keluar dari aaPanel** (tanpa downtime):
   - `vhost/nginx/*.conf` → `/etc/nginx/conf.d/`
   - `vhost/nginx/{extension,well-known,rewrite,sub_dir}` → `/etc/nginx/{extension,well-known,rewrite-global,sub_dir}`
   - cert → `/etc/nginx/cert/`; include path di-rewrite
   - salinan `nginx.conf` → `/etc/nginx/nginx.nyala.conf`, include vhost diarahkan ke `/etc/nginx/conf.d/*.conf`
   - `nginx -t` lulus, drop-in systemd `nginx.service.d/nyala.conf` menjalankan nginx dengan config baru.
2. **SSL pindah ke certbot** (panel BT punya cron renewal sendiri yang bergantung pada `pyenv`/`acme_v2`):
   - `certbot` via apt (mirror diarahkan ke archive.ubuntu.com karena `mirrors.tencentyun.com` tak resolve dengan DNS 8.8.8.8)
   - webroot `/.well-known/acme-challenge/` disisipkan ke tiap vhost
   - sertifikat LE diterbitkan untuk privatesetra.net(+www), dev, staging, omni, waha, setra.ai.id
   - `certbot.timer` aktif; 3 cron `tepatwaktu-*-ssl` dipindah ke `/root/backup-cron-aapanel/`
3. **Matikan panel aaPanel**: `btpanel` & `BT-FirewallServices` `masked`, `bt` disabled, proses webserver panel dihentikan, blok `listen 888` dihapus dari nginx.
4. **Pindahkan direktori panel**: `/www/server/panel` → `/www/server/panel.removed-<ts>` (1.2 GB, disimpan untuk rollback; hapus setelah stabil).

## Hasil verifikasi pasca-migrasi

Semua domain merespons dengan sertifikat LE yang sah (curl tanpa `-k`): privatesetra.net 200, www 200, dev 200, staging 200, omni 301, waha 401, setra.ai.id 200, workspace 200.
Layanan: nginx, php-fpm-84, mysqld, nyala-core, nyala-agent, certbot.timer — semua active.

## Yang sengaja TIDAK dikerjakan (sisa)

- **workspace.nyalanesia.id**: DNS melewati Cloudflare sehingga HTTP-01 gagal; memakai sertifikat lama. Perlu DNS-01 (token Cloudflare) bila ingin renewal otomatis.
- **project28.tech**: sertifikat wildcard self-signed (10 tahun) — kondisi lama, belum diganti. Perlu DNS-01 untuk wildcard LE.
- **nginx masih binary aaPanel** (`/www/server/nginx`), PHP `php-fpm-84` dan MariaDB juga masih dari aaPanel — berfungsi normal; penggantian ke runtime NyalaPanel = tahap berikutnya.
- **OpenResty NyalaPanel** belum dipasang; situs masih dilayani nginx host. Cutover ke OpenResty NyalaPanel butuh jendela maintenance (port 80/443 hanya bisa dipegang satu proses).

## Rollback

1. `mv /www/server/panel.removed-<ts> /www/server/panel`
2. `rm /etc/systemd/system/nginx.service.d/nyala.conf && systemctl daemon-reload && systemctl restart nginx`
3. `systemctl unmask btpanel BT-FirewallServices && systemctl start btpanel`
4. Kembalikan cron dari `/root/backup-cron-aapanel/`.

## Cutover ke OpenResty NyalaPanel (80/443) — dieksekusi

**Aplikasi**: `openresty` v1.31.8.1-2-1-noble (appDetailId 30), network mode **host**, container `1Panel-openresty-AD9V`, conf host di `/opt/nyala/www/conf.d`, SSL di `…/openresty/conf/ssl`.

**Tambahan mount** (`docker-compose.override.yml` di `/opt/nyala/apps/openresty/openresty/`):
`/www/wwwroot`, `/www/server`, `/www/wwwlogs`, `/tmp` (socket PHP), `/var/www/certbot`, `/etc/nginx` (ro), `/etc/letsencrypt` (ro).

**Langkah**: vhost host disalin ke `conf.d` OpenResty (port 8081/8443 dulu) → semua domain diuji lewat Host header → nginx host dihentikan → baris `listen` dipindah ke 80/443 → container restart → verifikasi publik.

**Hasil**: 8 domain merespons dari internet (privatesetra 200, www 200, dev 200, staging 200, omni 307, waha 401, setra.ai.id 200, workspace 200); OpenResty ~21 MB RAM; nginx host `inactive` + disabled; panel NyalaPanel tetap sehat.

**Renewal**: `certbot.timer` + deploy hook `/etc/letsencrypt/renewal-hooks/deploy/10-nyala-reload.sh` (reload OpenResty). Uji `certbot renew --dry-run` untuk dev.privatesetra.net: sukses.

### Jebakan yang ditemui saat cutover
1. **Include relatif** di vhost (`include enable-php-84.conf;`) harus jadi absolut (`/etc/nginx/...`) karena container punya prefix sendiri; `/etc/nginx` + sub_dir/extension/well-known harus di-mount.
2. **Menulis ulang port dengan regex `(80|443)` tanpa batas digit** menghasilkan `808181` — gunakan pola angka penuh `(\d+)` dan peta 80→X, 443→Y.
3. **`/var/www/certbot` wajib di-mount**; tanpa itu penerbitan ulang sertifikat gagal (webroot tidak terlihat dari container).
4. **fastcgi socket** `/tmp/php-cgi-84.sock` jalan setelah `/tmp` di-mount; PHP-FPM host tetap dipakai (belum dipindah ke runtime NyalaPanel).
5. Kalau tag OpenResty di-upgrade dari panel, override mount & conf hasil konversi harus disinkronkan ulang (`scripts/openresty-sync-vhosts.sh`).

### Sisa
- `project28.tech` (wildcard self-signed) dan `9router` (tanpa TLS) belum pakai sertifikat LE.
- Situs masih dikelola sebagai file conf di `conf.d`, **belum terdaftar sebagai website di DB panel** (UI belum menampilkannya); mendaftarkan lewat UI/API = langkah berikutnya.
- `workspace.nyalanesia.id` sertifikat lama (Cloudflare) — perlu DNS-01.

## Uninstall NyalaPanel (server dikosongkan untuk source baru)

Tujuan: panel hilang total, **8 situs tetap dilayani**. Urutannya penting — OpenResty dilepas dulu, baru panel dihapus.

1. **OpenResty dijadikan stack mandiri**: `/srv/nyala-openresty` (`docker-compose.yml`, `conf/`, `conf.d/`, `1pwaf/`, `log/`, `root/`) dengan nama container `nyala-openresty`, image `1panel/openresty:1.31.8.1-2-1-noble`, network host, `restart: always`. Mount: `/www/wwwroot`, `/www/server`, `/www/wwwlogs`, `/tmp`, `/var/www/certbot`, `/etc/nginx` (ro), `/etc/letsencrypt` (ro), `/etc/localtime`.
   - Swap: stop container lama → `docker compose -p nyala-openresty up -d` (downtime ±3 detik), semua domain diuji langsung 200.
2. **Panel dihapus**: `nyala-core`/`nyala-agent` disable + unit dihapus, binary & `/usr/local/bin/nyalactl` dihapus, `/opt/nyala` (247 MB) dihapus, container `1Panel-openresty-AD9V` dihapus, aturan ufw `8888` dihapus.
3. **Sisa aaPanel dibersihkan**: `/www/server/panel.removed-*` (1,2 GB), drop-in systemd nginx, `nginx` di-mask.
4. **Hook certbot diperbarui** ke container baru: `/etc/letsencrypt/renewal-hooks/deploy/10-nyala-reload.sh` → `docker exec nyala-openresty nginx -s reload` (diuji, reload ok).

**Hasil verifikasi publik**: privatesetra 200, www 200, dev 200, staging 200, omni 307, waha 401, setra.ai.id 200, workspace 200. Port 8888 tertutup, 0 unit panel, 0 proses panel, container `nyala-openresty` (restart always, docker enabled). Layanan tetap: php-fpm-84, mysqld, certbot.timer; nginx `inactive`+masked.

**Yang masih tersisa di server** (bukan milik panel): `/www/server` 713 MB (nginx binary, PHP 8.4, MariaDB), `/www/wwwroot` (isi situs), `/srv/nyala-openresty` 50 MB, `/root/backup-aapanel-*` (arsip konfigurasi+DB), dump DB di `/root/.my.cnf` (kredensial MySQL root, mode 600).
