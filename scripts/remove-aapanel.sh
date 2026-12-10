#!/usr/bin/env bash
# Tahap akhir: matikan sisa aaPanel dan pindahkan direktori panel keluar dari jalur.
set -uo pipefail

echo "== mask service BT =="
systemctl mask btpanel.service BT-FirewallServices.service >/dev/null 2>&1 || true
systemctl disable bt.service >/dev/null 2>&1 || true
for s in btpanel BT-FirewallServices bt; do printf "%-24s %s\n" "$s" "$(systemctl is-enabled $s 2>/dev/null || echo -)"; done

echo
echo "== hentikan proses sisa =="
pkill -f "/www/server/panel" 2>/dev/null && echo "proses panel dihentikan" || echo "tidak ada proses panel"

echo
echo "== pindahkan direktori panel =="
TS=$(date +%Y%m%d-%H%M%S)
if [ -d /www/server/panel ]; then
    mv /www/server/panel "/www/server/panel.removed-$TS" && echo "dipindah ke /www/server/panel.removed-$TS"
fi
echo "$TS" > /root/AAPANEL_REMOVED_AT

echo
echo "== uji situs setelah pemindahan =="
for d in privatesetra.net www.privatesetra.net dev.privatesetra.net staging.privatesetra.net \
         omni.privatesetra.net waha.privatesetra.net setra.ai.id workspace.nyalanesia.id; do
    code=$(curl -s -o /dev/null -m 8 -w "%{http_code}" --resolve "$d:443:127.0.0.1" "https://$d/" 2>/dev/null || echo ERR)
    printf "%-32s %s\n" "$d" "$code"
done

echo
echo "== layanan inti =="
for s in nginx php-fpm-84 mysqld nyala-core nyala-agent certbot.timer; do printf "%-18s %s\n" "$s" "$(systemctl is-active $s 2>/dev/null)"; done
