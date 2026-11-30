# tuai-mt5-ea

Expert Advisor MetaTrader 5 milik Tan.

| File | Isi |
|---|---|
| `TPSL_Sound.mq5` | **TAN_CUSTOM_CHART**: suara TP/SL, SL/TP otomatis, breakeven + trailing, info P/L & risk di garis, kartu info, rem harian, berita, sesi, tombol CLOSE ALL. Pasang di **satu** chart, yaitu simbol yang ditradingkan. |
| `update.bat` | `git pull` lalu compile semua `.mq5` di folder ini. |

## Pasang sekali per PC/VM

1. Install [Git for Windows](https://git-scm.com/download/win). Repo ini publik, jadi clone dan pull tidak perlu login GitHub.
2. Di MT5: **File → Open Data Folder**, lalu masuk ke `MQL5\Experts`.
3. Buka Command Prompt di folder itu, lalu jalankan:
   ```bat
   git clone https://github.com/logika-id/tuai-mt5-ea.git
   ```
4. Klik dua kali `tuai-mt5-ea\update.bat` untuk compile pertama kali.
5. Di MT5 Navigator, buka **Expert Advisors → tuai-mt5-ea → TPSL_Sound**, lalu seret ke chart dan nyalakan **Allow Algo Trading**.

Kalau sebelumnya EA dipasang dari `MQL5\Experts\TPSL_Sound.ex5` (di luar folder repo), lepas EA lama itu dari chart dan hapus filenya, supaya tidak tertukar. Simpan dulu input lama (**Save** di tab Inputs → file `.set`), lalu **Load** di EA yang baru.

## Update

Klik dua kali `update.bat`. Kalau compile sukses, MT5 otomatis memuat ulang EA yang menempel di chart dengan versi baru, dan input yang sudah diatur tetap. Kalau compile gagal, EA di chart tetap versi lama dan log error ditampilkan.

Jangan edit file langsung di folder ini di PC trading: `git pull --ff-only` akan menolak kalau ada perubahan lokal. Perubahan masuk lewat repo.

## Riwayat versi

Ada di header `TPSL_Sound.mq5`, mulai v2.40:

- **v2.40**: label garis harga tidak menimpa kartu info atau tombol CLOSE ALL, dan tidak saling tumpuk.
- **v2.50**: rem harian. Rugi floating yang lewat batas hanya memunculkan peringatan. Kunci aktif kalau rugi yang sudah ditutup mencapai batas. CLOSE ALL tidak pernah dihalangi.
