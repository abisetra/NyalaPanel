#!/usr/bin/env bash
# Verifikasi situs pasca-migrasi konfigurasi + siapkan renewal certbot.
set -uo pipefail

echo "== reload nginx =="
systemctl reload nginx && echo "reload ok"

echo
echo "== verifikasi domain =="
check() {
    local d=$1
    local h s
    h=$(curl -s -o /dev/null -m 8 -w "%{http_code}" --resolve "$d:80:127.0.0.1" "http://$d/" 2>/dev/null || echo ERR)
    s=$(curl -s -o /dev/null -m 8 -w "%{http_code}" --resolve "$d:443:127.0.0.1" "https://$d/" 2>/dev/null || echo ERR)
    printf "%-32s http=%-4s https=%s\n" "$d" "$h" "$s"
}
for d in privatesetra.net www.privatesetra.net dev.privatesetra.net staging.privatesetra.net \
         omni.privatesetra.net waha.privatesetra.net setra.ai.id workspace.nyalanesia.id \
         9router.privatesetra.net project28.tech; do
    check "$d"
done

echo
echo "== arsipkan cron SSL lama (diganti certbot.timer) =="
mkdir -p /root/backup-cron-aapanel
for f in /etc/cron.d/tepatwaktu-ssl /etc/cron.d/tepatwaktu-dev-ssl /etc/cron.d/tepatwaktu-staging-ssl; do
    [ -f "$f" ] && mv "$f" /root/backup-cron-aapanel/ && echo "dipindah: $(basename "$f")"
done
ls /root/backup-cron-aapanel

echo
echo "== certbot timer & uji renewal =="
systemctl is-enabled certbot.timer 2>/dev/null || systemctl enable --now certbot.timer
certbot renew --dry-run 2>&1 | tail -8
