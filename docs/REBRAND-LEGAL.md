# REBRAND & LEGAL — NyalaPanel

> Bukan nasihat hukum; ini checklist kepatuhan lisensi yang konservatif.

## 1. Dasar lisensi

- Source `1Panel-dev/1Panel` berlisensi **GPL-3.0**. Fork, modifikasi, dan redistribusi (termasuk untuk penggunaan komersial) **diizinkan**, dengan syarat utama:
  1. Distribusi (binary/source) harus tetap **GPL-3.0** dan menyertakan source atau penawaran source.
  2. **Pertahankan semua copyright notice & header lisensi** di file upstream.
  3. Tandai file yang dimodifikasi ("modified by NyalaPanel, <tanggal>") — GPL §5a.
  4. Sertakan salinan LICENSE GPL-3.0 utuh.
- **Binary rilis resmi upstream** diunduh via installer mereka ber-EULA "FIT2CLOUD Community License" yang berbeda. Kita **tidak mendistribusikan binary mereka** — kita build dari source GPL dan mendistribusikan hasil build kita di bawah GPL-3.0. Jangan menyalin script `quick_start.sh` mereka yang mengunduh binary ber-EULA.
- Kode xpack (Pro) tidak publik → tidak ada kode tertutup yang ikut ter-fork. Fitur Pro ditulis ulang bersih (clean-room dari spesifikasi fitur publik, bukan reverse engineering binary).

## 2. Merek dagang

GPL tidak memberi hak atas merek. Wajib:
- [ ] Ganti nama "1Panel", "FIT2CLOUD", "飞致云" di semua UI, docs, installer, systemd unit, nama binary, direktori, email template.
- [ ] Logo, favicon, splash, screenshot docs → aset NyalaPanel sendiri.
- [ ] Jangan gunakan nama domain/akun yang mengesankan afiliasi resmi (mis. `1panel-nyala.*`); pakai `nyalapanel.*`.
- [ ] README & halaman Tentang: "NyalaPanel adalah fork independen dari 1Panel (FIT2CLOUD), tidak berafiliasi dengan pengembang asli."

## 3. Atribusi (wajib dipertahankan)

- `LICENSE` — GPL-3.0 utuh.
- `NOTICE` — "NyalaPanel. Copyright (C) 2026 Abi Setra / Nyalanesia. Berbasis 1Panel, Copyright (C) FIT2CLOUD Co., Ltd. dan kontributor 1Panel (https://github.com/1Panel-dev/1Panel), berlisensi GPL-3.0. Dimodifikasi: rebrand, reimplementasi fitur terbuka, WordPress Manager."
- Header copyright di file upstream: **jangan dihapus**; tambahkan baris modifikasi bila file diubah signifikan.

## 4. Dependensi pihak ketiga

| Komponen | Lisensi | Kewajiban |
|---|---|---|
| 1Panel (basis) | GPL-3.0 | Seperti di atas |
| App store upstream (`1Panel-dev/appstore`) | GPL-3.0 (verifikasi saat fork) | Mirror harus sertakan LICENSE + atribusi |
| Coraza | Apache-2.0 | Kompatibel GPL-3.0; sertakan NOTICE Apache |
| OWASP CRS | Apache-2.0 | Sertakan atribusi |
| ClamAV | GPL-2.0 | Dipanggil sebagai proses terpisah (bukan linking) — aman |
| Image Docker wordpress/mariadb | GPL-2.0 / GPL-2.0-only | Dijalankan sebagai container terpisah, bukan karya turunan panel |

## 5. Checklist rebrand teknis (eksekusi M0)

- [ ] `Makefile`: CORE_NAME/AGENT_NAME → nyala-core/nyala-agent.
- [ ] Frontend: judul, logo, favicon, manifest, string produk via i18n/brand config.
- [ ] i18n backend (`core/i18n`, `agent/i18n`): string produk.
- [ ] Direktori default `/opt/1panel` → `/opt/nyalapanel`; systemd unit; nama DB/log.
- [ ] URL: update check, appstore, resource CDN → repo/CDN sendiri.
- [ ] Hapus semua license/activation gate (inventaris di `docs/xpack-inventory.md`).
- [ ] `grep -ri "1panel\|fit2cloud"` pasca-rebrand: hasil yang tersisa HANYALAH module path Go (disengaja, lihat ARCHITECTURE §2), atribusi legal, dan tautan upstream.
