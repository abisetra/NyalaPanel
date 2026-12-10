#!/usr/bin/env bash
# Uninstall NyalaPanel dari VPS. Situs tetap dilayani container nyala-openresty (/srv).
set -uo pipefail

echo "== 1. hentikan & hapus service panel =="
for s in nyala-core nyala-agent; do
    systemctl disable --now "$s" >/dev/null 2>&1
    rm -f "/etc/systemd/system/$s.service"
done
systemctl daemon-reload
echo "   unit tersisa: $(systemctl list-unit-files 2>/dev/null | grep -c 'nyala-core\|nyala-agent')"

echo "== 2. hapus binary & control file =="
rm -f /usr/local/bin/nyala-core /usr/local/bin/nyala-agent /usr/local/bin/nyalactl

echo "== 3. hapus container lama & app panel =="
docker rm -f 1Panel-openresty-AD9V >/dev/null 2>&1
docker image prune -f >/dev/null 2>&1 || true

echo "== 4. hapus direktori panel =="
du -sh /opt/nyala 2>/dev/null
rm -rf /opt/nyala

echo "== 5. bersihkan firewall panel (8888) =="
ufw delete allow 8888/tcp >/dev/null 2>&1 || true
ufw delete allow 8888/tcp >/dev/null 2>&1 || true
echo "   aturan 8888 tersisa: $(ufw status | grep -c 8888)"

echo "== 6. hapus sisa aaPanel yang sudah tidak dipakai =="
rm -rf /www/server/panel.removed-* 2>/dev/null
rm -f /etc/systemd/system/nginx.service.d/nyala.conf
systemctl daemon-reload
systemctl mask nginx >/dev/null 2>&1 || true

echo "== 7. verifikasi =="
for d in privatesetra.net www.privatesetra.net dev.privatesetra.net staging.privatesetra.net \
         omni.privatesetra.net waha.privatesetra.net setra.ai.id workspace.nyalanesia.id; do
    s=$(curl -s -o /dev/null -m 8 -w "%{http_code}" --resolve "$d:443:127.0.0.1" "https://$d/" 2>/dev/null || echo ERR)
    printf "   %-30s %s\n" "$d" "$s"
done
echo
echo "   port 8888 : $(ss -ltn | grep -c ':8888 ')"
echo "   proses nyala-core/agent: $(pgrep -c -f 'nyala-core|nyala-agent' || true)"
echo "   container : $(docker ps --format '{{.Names}}' | grep -i openresty | tr '\n' ' ')"
echo "   disk /    : $(df -h / | awk 'NR==2{print $3" / "$2" ("$5")"}')"
echo "   layanan   : nginx=$(systemctl is-active nginx 2>/dev/null) php=$(systemctl is-active php-fpm-84) db=$(systemctl is-active mysqld) certbot=$(systemctl is-active certbot.timer)"
