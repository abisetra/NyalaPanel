#!/usr/bin/env python3
"""Normalisasi baris listen conf OpenResty: port 80->HTTP, 443->HTTPS (aman untuk port lain)."""
import glob
import re
import sys

http = sys.argv[1] if len(sys.argv) > 1 else "8081"
https = sys.argv[2] if len(sys.argv) > 2 else "8443"

pat = re.compile(r"^(\s*)listen\s+(\[::\]:)?(\d+)(.*)$")
changed = 0
for f in glob.glob("/opt/nyala/www/conf.d/*.conf") + glob.glob(
    "/opt/nyala/apps/openresty/openresty/conf/default/*.conf"
):
    out = []
    for line in open(f):
        m = pat.match(line.rstrip("\n"))
        if m:
            indent, v6, port, rest = m.groups()
            if port == "80":
                port = http
            elif port == "443":
                port = https
            out.append(f"{indent}listen {v6 or ''}{port}{rest}\n")
            changed += 1
        else:
            out.append(line)
    open(f, "w").writelines(out)
print(f"baris listen diubah: {changed}")
