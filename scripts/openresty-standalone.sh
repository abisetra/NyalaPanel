#!/usr/bin/env bash
# Lepaskan OpenResty dari NyalaPanel: jadikan stack mandiri di /srv/nyala-openresty,
# lalu hentikan container lama. Situs tetap dilayani sepanjang proses (kecuali ±3 detik swap).
set -uo pipefail

SRC=/opt/nyala/apps/openresty/openresty
DST=/srv/nyala-openresty
OLD=1Panel-openresty-AD9V
NEW=nyala-openresty
IMG=1panel/openresty:1.31.8.1-2-1-noble

echo "== 1. salin konfigurasi =="
mkdir -p "$DST"
cp -a "$SRC/conf" "$DST/conf"
cp -a "$SRC/root" "$DST/root"
cp -a "$SRC/1pwaf" "$DST/1pwaf"
mkdir -p "$DST/log"
cp -a /opt/nyala/www/conf.d "$DST/conf.d"
mkdir -p "$DST/stream.d" && cp -a /opt/nyala/www/stream.d/. "$DST/stream.d/" 2>/dev/null || true
echo "   conf: $(ls "$DST/conf" | wc -l) item, vhost: $(ls "$DST/conf.d"/*.conf | wc -l)"

echo "== 2. tulis compose mandiri =="
cat > "$DST/docker-compose.yml" <<YAML
services:
  openresty:
    image: ${IMG}
    container_name: ${NEW}
    network_mode: host
    restart: always
    labels:
      createdBy: nyala-standalone
    volumes:
      - ./conf/nginx.conf:/usr/local/openresty/nginx/conf/nginx.conf
      - ./conf/fastcgi_params:/usr/local/openresty/nginx/conf/fastcgi_params
      - ./conf/fastcgi-php.conf:/usr/local/openresty/nginx/conf/fastcgi-php.conf
      - ./conf/mime.types:/usr/local/openresty/nginx/conf/mime.types
      - ./conf/default:/usr/local/openresty/nginx/conf/default/
      - ./conf/ssl:/usr/local/openresty/nginx/conf/ssl/
      - ./conf/modules-enabled:/usr/local/openresty/nginx/conf/modules-enabled/:ro
      - ./conf/http.d:/usr/local/openresty/nginx/conf/http.d/:ro
      - ./log:/var/log/nginx
      - ./root:/usr/share/nginx/html
      - ./1pwaf/data:/usr/local/openresty/1pwaf/data
      - ./conf.d:/usr/local/openresty/nginx/conf/conf.d/
      - ./stream.d:/usr/local/openresty/nginx/conf/stream.d/
      - /www/wwwroot:/www/wwwroot
      - /www/server:/www/server
      - /www/wwwlogs:/www/wwwlogs
      - /var/www/certbot:/var/www/certbot:ro
      - /tmp:/tmp
      - /etc/nginx:/etc/nginx:ro
      - /etc/letsencrypt:/etc/letsencrypt:ro
      - /etc/localtime:/etc/localtime:ro
YAML

echo "== 3. swap container (downtime singkat) =="
docker stop "$OLD" >/dev/null 2>&1
cd "$DST" && docker compose -p nyala-openresty up -d 2>&1 | tail -3

echo "== 4. tunggu dan uji =="
ok=0
for _ in $(seq 1 20); do
    sleep 1
    if curl -s -o /dev/null -m 3 -H "Host: privatesetra.net" http://127.0.0.1/; then ok=1; break; fi
done
echo "   core web: ok=$ok"

for d in privatesetra.net www.privatesetra.net dev.privatesetra.net staging.privatesetra.net \
         omni.privatesetra.net waha.privatesetra.net setra.ai.id workspace.nyalanesia.id; do
    s=$(curl -s -o /dev/null -m 8 -w "%{http_code}" --resolve "$d:443:127.0.0.1" "https://$d/" 2>/dev/null || echo ERR)
    printf "   %-30s %s\n" "$d" "$s"
done

echo "== 5. status container =="
docker ps --format "{{.Names}} {{.Status}}" | grep -i openresty
