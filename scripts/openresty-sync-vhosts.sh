#!/usr/bin/env bash
# Sinkronkan vhost nginx host (/etc/nginx/conf.d) -> conf OpenResty NyalaPanel.
# Port diatur terpisah oleh fix-openresty-listen.py.
set -euo pipefail

OUT=/opt/nyala/www/conf.d
SRC=/etc/nginx/conf.d
CT=1Panel-openresty-AD9V

mkdir -p "$OUT"
rm -f "$OUT"/*.conf

for f in "$SRC"/*.conf; do
    name=$(basename "$f")
    case "$name" in
        0.default.conf|phpfpm_status.conf|waf2monitor_data.conf) continue ;;
    esac
    sed -E -e "s#include[[:space:]]+([^;/]+);#include /etc/nginx/\\1;#" "$f" > "$OUT/$name"
done

# include relatif di dalam file yang di-include (sub_dir/extension) -> absolut
python3 - <<'PY'
import glob, re
for f in glob.glob("/etc/nginx/sub_dir/**/*.conf", recursive=True) + glob.glob("/etc/nginx/extension/**/*.conf", recursive=True) + glob.glob("/etc/nginx/well-known/*.conf"):
    s = open(f).read()
    s2 = re.sub(r"include\s+([^;/]+);", lambda m: "include /etc/nginx/" + m.group(1).strip() + ";", s)
    if s2 != s:
        open(f, "w").write(s2)
PY

echo "== file conf.d: $(ls "$OUT" | wc -l) =="
docker exec "$CT" nginx -t 2>&1 | tail -2
