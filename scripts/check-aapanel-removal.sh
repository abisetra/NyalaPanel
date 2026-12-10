#!/usr/bin/env bash
# Pemeriksaan sebelum penghapusan direktori aaPanel.
set -u
echo "== referensi /www/server/panel di config nginx =="
grep -rn "/www/server/panel" /etc/nginx/*.conf /etc/nginx/conf.d/*.conf 2>/dev/null | head -8 || true

echo
echo "== cron yang menyebut bt/panel =="
grep -rln "bt\|panel" /etc/cron.d/ /var/spool/cron/crontabs/ 2>/dev/null | head -10 || true

echo
echo "== proses BT yang masih jalan =="
ps -eo pid,cmd | grep -Ei "[b]tpanel|/www/server/panel" | head -10 || true

echo
echo "== php-fpm independen? =="
grep -n "panel" /etc/init.d/php-fpm-84 2>/dev/null | head -3 || true
ls -l /www/server/php/84/etc/php-fpm.conf 2>/dev/null || true

echo
echo "== unit BT =="
systemctl list-unit-files 2>/dev/null | grep -Ei "bt|panel" | head -8 || true

echo
echo "== ukuran /www/server/panel =="
du -sh /www/server/panel 2>/dev/null || true
