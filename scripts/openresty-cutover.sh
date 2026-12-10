#!/usr/bin/env bash
# Cutover: OpenResty NyalaPanel mengambil alih port 80/443 dari nginx host.
set -uo pipefail
CT=1Panel-openresty-AD9V

echo "== 1. hentikan nginx host =="
systemctl stop nginx && echo "nginx stop: ok"

echo "== 2. pindahkan listen OpenResty ke 80/443 =="
sed -i -E 's#^([[:space:]]*listen[[:space:]]+(\[::\]:)?)8081#\180#; s#^([[:space:]]*listen[[:space:]]+(\[::\]:)?)8443#\1443#' /opt/nyala/www/conf.d/*.conf /opt/nyala/apps/openresty/openresty/conf/default/*.conf
grep -rh "listen" /opt/nyala/www/conf.d/*.conf | grep -E "listen .*(80|443)[ ;]" | head -4

echo "== 3. restart container =="
docker restart "$CT" >/dev/null
for i in $(seq 1 20); do
    sleep 2
    if curl -s -o /dev/null -m 2 --resolve privatesetra.net:80:127.0.0.1 http://privatesetra.net/ ; then break; fi
done

echo "== 4. verifikasi domain di 80/443 =="
for d in privatesetra.net www.privatesetra.net dev.privatesetra.net staging.privatesetra.net \
         omni.privatesetra.net waha.privatesetra.net setra.ai.id workspace.nyalanesia.id \
         9router.privatesetra.net project28.tech; do
    h=$(curl -s -o /dev/null -m 8 -w "%{http_code}" --resolve "$d:80:127.0.0.1" "http://$d/" 2>/dev/null || echo ERR)
    s=$(curl -s -o /dev/null -m 8 -w "%{http_code}" --resolve "$d:443:127.0.0.1" "https://$d/" 2>/dev/null || echo ERR)
    printf "%-30s http=%-4s https=%s\n" "$d" "$h" "$s"
done

echo "== 5. status akhir =="
ss -ltn | grep -E ":(80|443|8081|8443) " | awk '{print $4}' | sort -u | tr '\n' ' '; echo
printf "nginx     : %s\n" "$(systemctl is-active nginx)"
printf "openresty : %s\n" "$(docker inspect -f '{{.State.Status}}' "$CT")"
