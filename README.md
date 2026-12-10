# NyalaPanel

Panel manajemen server Linux open source untuk kebutuhan pribadi/Nyalanesia — fork dari [1Panel](https://github.com/1Panel-dev/1Panel) (GPL-3.0) yang di-rebrand, dengan **semua fitur terbuka** (termasuk yang di upstream berbayar/Pro) plus **WordPress Manager** ala aaPanel.

> Status: **Fase dokumentasi** — kode belum di-fork. Mulai dari `docs/ROADMAP.md` milestone M0.

## Dokumen

| Dokumen | Isi |
|---|---|
| [docs/PRD.md](docs/PRD.md) | Product Requirements: visi, scope, non-goals, risiko |
| [docs/REQUIREMENTS.md](docs/REQUIREMENTS.md) | Requirement fungsional (FR-*) & non-fungsional (NFR-*) ber-ID |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | Arsitektur fork, strategi xpack replacement, kebijakan merge upstream |
| [docs/ROADMAP.md](docs/ROADMAP.md) | Milestone M0–M5 dengan exit criteria |
| [docs/WORDPRESS-MANAGER.md](docs/WORDPRESS-MANAGER.md) | Spesifikasi modul WordPress Manager |
| [docs/REBRAND-LEGAL.md](docs/REBRAND-LEGAL.md) | Kewajiban GPL-3.0, checklist rebrand & atribusi |
| [AGENTS.md](AGENTS.md) | Panduan untuk AI coding agent yang mengerjakan repo ini |

## Ringkasan keputusan

- **Basis**: fork `1Panel-dev/1Panel` branch `dev-v2` (Go 73% + Vue 26%).
- **Lisensi**: tetap **GPL-3.0** (wajib, lihat REBRAND-LEGAL). Nama/brand diganti total menjadi NyalaPanel.
- **Fitur Pro yang dibuka** (ditulis ulang, bukan "unlock" — kode xpack tidak ada di repo publik): WAF penuh (engine Coraza), uptime monitoring, alert Telegram/email, anti-tamper, virus scan terjadwal (ClamAV), custom branding.
- **Tambahan baru**: WordPress Manager (deploy 1-klik, WP-CLI, staging/clone, plugin/theme, hardening, backup).
- **Target**: server pribadi, Ubuntu 22.04/24.04 & Debian 12 lebih dulu.
