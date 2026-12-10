#!/usr/bin/env bash
# Pindahkan seluruh include vhost dari aaPanel ke /etc/nginx, lalu uji nginx.
set -euo pipefail

SRC=/www/server/panel/vhost
DST=/etc/nginx

for d in well-known rewrite sub_dir; do
    if [ -d "$SRC/nginx/$d" ]; then
        mkdir -p "$DST/$d"
        cp -a "$SRC/nginx/$d/." "$DST/$d/"
        echo "salin: $d"
    fi
done
# rewrite (global) kalau ada
[ -d "$SRC/rewrite" ] && { mkdir -p "$DST/rewrite-global"; cp -a "$SRC/rewrite/." "$DST/rewrite-global/"; echo "salin: rewrite-global"; }

sed -i "s#/www/server/panel/vhost/nginx/well-known/#/etc/nginx/well-known/#g" "$DST"/conf.d/*.conf
sed -i "s#/www/server/panel/vhost/nginx/sub_dir/#/etc/nginx/sub_dir/#g" "$DST"/conf.d/*.conf
sed -i "s#/www/server/panel/vhost/rewrite/#/etc/nginx/rewrite-global/#g" "$DST"/conf.d/*.conf

# nginx.conf utama (bukan yang dipakai, tapi rapikan)
sed -i "s#/www/server/panel/vhost/nginx/#/etc/nginx/conf.d/#g" "$DST/nginx.conf" 2>/dev/null || true

echo "== sisa referensi panel di config nginx =="
grep -rn "/www/server/panel" "$DST"/*.conf "$DST"/conf.d/*.conf 2>/dev/null | head -5 || echo "(bersih)"

echo "== test config =="
/www/server/nginx/sbin/nginx -t -c /etc/nginx/nginx.nyala.conf 2>&1 | tail -2
