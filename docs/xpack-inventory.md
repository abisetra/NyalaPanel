# Inventaris xpack (upstream 1Panel v2 → NyalaPanel)

Dihasilkan dari `grep -rn xpack --include=*.go` pada fork (commit awal, branch `main` di atas `dev-v2`).

## Ringkasan

- **78 file Go** menyebut `xpack`, total **374 baris**.
- `xpack` di repo publik **bukan** kode fitur Pro — ia lapisan *interface* + implementasi community (`//go:build !xpack && !enterprise`). Kode Pro sebenarnya tidak didistribusikan. Karena itu tidak ada "lisensi tersembunyi" untuk dibuka: fitur Pro **ditulis ulang** (lihat ROADMAP M3–M4).

## Sebaran per area

| Area | Baris | Arti |
|---|---|---|
| `app/service/**` | 124 | Panggilan fitur/layanan lewat provider xpack |
| Lain-lain (`constant`, `cmd`, `utils`) | 134 | Nama header API, docs swagger, konstanta |
| `init/migration/**` | 46 | Registrasi menu & migrasi data Pro |
| `middleware/**` | 33 | Gate otorisasi, demo mode, IP limit |
| `init/router/**` | 24 | Penyembunyian/registrasi route Pro |
| `utils/xpack/**` (stub) | 13 | Interface + implementasi community |

## File stub inti (implementasi community)

| File | Isi | Dampak ke fitur |
|---|---|---|
| `core/utils/xpack/community.go` | `IsMasterProductPro() false`, `VMCountLimit() 1`, `AuthProvider`, `MultiNodeProvider` | Multi-node & VM dibatasi 1 |
| `core/utils/xpack/helper/auth_helper.go` | Implementasi auth OSS (login, MFA, passkey, API key) | Berfungsi normal |
| `core/utils/xpack/providers/mcp.go` | Interface provider MCP | MCP berjalan dengan implementasi community |
| `agent/utils/xpack/community.go` | Implementasi community agent | — |
| `agent/utils/xpack/alert_delivery.go` | Delivery alert community | Kanal alert terbatas |
| `core/init/router/ops_report_xpack.go` | Route ops-report khusus build xpack | Route monitoring Pro tidak ada di build OSS |

## Rencana penggantian (M3–M4)

1. `IsMasterProductPro()` → `true` dan hapus semua percabangan UI/route yang menyembunyikan fitur.
2. `VMCountLimit()` → tanpa batas.
3. `MultiNodeProvider` → implementasi penuh (arsitektur core↔agent sudah tersedia).
4. Alert delivery → Telegram/SMTP/webhook (FR-MON-03).
5. WAF, uptime monitor, anti-tamper, virus scan → modul baru `nyala_*` (bukan mengubah stub).

Aturan: jangan menambah percabangan baru pada `xpack`; modul baru berdiri sendiri agar merge upstream tetap murah.
