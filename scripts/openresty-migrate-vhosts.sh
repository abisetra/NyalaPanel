#!/usr/bin/env bash
# Konversi vhost /etc/nginx/conf.d (nginx host) menjadi conf OpenResty NyalaPanel.
# Port tujuan: HTTP_PORT/HTTPS_PORT (default 8081/8443 untuk uji).
set -euo pipefail

OUT=/opt/nyala/www/conf.d
SRC=/etc/nginx/conf.d
HTTP_PORT="${HTTP_PORT:-8081}"
HTTPS_PORT="${HTTPS_PORT:-8443}"
CT=1Panel-openresty-AD9V

mkdir -p "$OUT"
rm -f "$OUT"/*.conf

for f in "$SRC"/*.conf; do
    name=$(basename "$f")
    case "$name" in
        0.default.conf|phpfpm_status.conf|waf2monitor_data.conf) continue ;;
    esac
    out="$OUT/$name"
    sed -E \
        -e "s#^\s*listen\s+\[::\]:80;#    listen [::]:${HTTP_PORT};#" \
        -e "s#^\s*listen\s+80;#    listen ${HTTP_PORT};#" \
        -e "s#^\s*listen\s+\[::\]:443\s+ssl;#    listen [::]:${HTTPS_PORT} ssl;#" \
        -e "s#^\s*listen\s+443\s+ssl;#    listen ${HTTPS_PORT} ssl;#" \
        -e "s#^\s*listen\s+\[::\]:443\s+quic;#    listen [::]:${HTTPS_PORT} quic;#" \
        -e "s#^\s*listen\s+443\s+quic;#    listen ${HTTPS_PORT} quic;#" \
        -e "s#/etc/nginx/#/etc/nginx-host/#g" \
        "$f" > "$out"
done

# catch-all: default server menolak TLS tanpa SNI valid
cat > /opt/nyala/apps/openresty/openresty/conf/default/00.default.conf <<EOF
server {
    listen ${HTTP_PORT} default_server;
    listen [::]:${HTTP_PORT} default_server;
    listen ${HTTPS_PORT} ssl default_server;
    listen [::]:${HTTPS_PORT} ssl default_server;
    server_name _;
    index 404.html;
    root /usr/share/nginx/html;
    ssl_reject_handshake on;
}
EOF
rm -f /opt/nyala/apps/openresty/openresty/conf/default/default.conf

echo "== konfigurasi dibuat: $(ls "$OUT" | wc -l) file =="
docker exec "$CT" nginx -t 2>&1 | tail -3
docker exec "$CT" nginx -s reload 2>&1 | tail -2
echo "== uji lokal container =="
curl -s -o /dev/null -m 6 -w "catchall8081=%{http_code}\n" http://127.0.0.1:${HTTP_PORT}/
