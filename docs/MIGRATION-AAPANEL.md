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
