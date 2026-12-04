# tuai-mt5-ea

Expert Advisor MetaTrader 5 milik Tan.

| File | Isi |
|---|---|
| `TPSL_Sound.mq5` | **TAN_CUSTOM_CHART**: suara TP/SL, SL/TP otomatis, auto breakeven + trailing (awalnya OFF, dinyalakan lewat tombol), info P/L & risk di garis, kartu info (termasuk floating per posisi), panel history trade hari ini, rem harian, berita, sesi, tombol CLOSE ALL, SET BE, PARTIAL, AUTO BE ON/OFF, TRAIL ON/OFF, HISTORY ON/OFF, dan UPDATE EA. Pasang di **satu** chart, yaitu simbol yang ditradingkan. |
| `update.bat` | `git pull` lalu compile semua `.mq5` di folder ini. Dijalankan oleh tombol UPDATE EA, atau klik dua kali manual. |

## Pasang sekali per PC/VM

1. Install [Git for Windows](https://git-scm.com/download/win). Repo ini publik, jadi clone dan pull tidak perlu login GitHub.
2. Di MT5: **File → Open Data Folder**, lalu masuk ke `MQL5\Experts`.
3. Buka Command Prompt di folder itu, lalu jalankan:
   ```bat
   git clone https://github.com/logika-id/tuai-mt5-ea.git
   ```
4. Klik dua kali `tuai-mt5-ea\update.bat` untuk compile pertama kali.
5. Di MT5 Navigator, buka **Expert Advisors → tuai-mt5-ea → TPSL_Sound**, lalu seret ke chart. Di jendela properti, centang **Allow Algo Trading**, lalu centang **Allow DLL imports** supaya tombol UPDATE EA bisa menjalankan `update.bat`. DLL yang dipakai hanya `shell32.dll` (`ShellExecuteW`), dan hanya dipanggil saat tombol itu diklik.

Kalau sebelumnya EA dipasang dari `MQL5\Experts\TPSL_Sound.ex5` (di luar folder repo), lepas EA lama itu dari chart dan hapus filenya, supaya tidak tertukar. Simpan dulu input lama (**Save** di tab Inputs → file `.set`), lalu **Load** di EA yang baru.

## Tombol di chart

Kartu info ada di pojok kiri bawah chart, dan di atasnya ada dua baris tombol:

```
[ PARTIAL ][ 50% ] [ SET BE ] [ CLOSE ALL (n) ]                  <- aksi posisi, hanya muncul kalau ada posisi
[ UPDATE EA ] [ AUTO BE: OFF ] [ TRAIL: OFF ] [ HISTORY: OFF ]   <- selalu ada, tepat di atas kartu
```

Posisi setiap tombol tetap, jadi muncul atau hilangnya tombol posisi tidak menggeser tombol lain. Panel history (kalau ON) adalah panel terpisah di sebelah kanan kartu info, dengan sisi bawah sejajar kartu.

| Tombol | Fungsi |
|---|---|
| **UPDATE EA** | Menjalankan `update.bat` (pull lalu compile) setelah konfirmasi. Butuh **Allow DLL imports**. |
| **AUTO BE: ON / OFF** | Menyalakan atau mematikan auto breakeven tanpa membuka properti EA. Kalau ON, SL digeser ke entry + `BE_Buffer` (default $0,10) begitu posisi untung ≥ `BE_Trigger` (default $1,50), sekali per posisi. Hijau = ON. Saat dimatikan, SL yang sudah di titik impas tetap di tempatnya. Tombol SET BE dan SET BE otomatis setelah PARTIAL tidak terpengaruh. Statusnya tersimpan seperti TRAIL; awalnya dari input `BE_Enable` (default OFF). |
| **TRAIL: ON / OFF** | Menyalakan atau mematikan trailing stop tanpa membuka properti EA. Hijau = ON. Saat dimatikan, SL yang sudah digeser tetap di tempatnya, hanya berhenti ikut harga. Auto breakeven diatur terpisah lewat tombol AUTO BE. Statusnya tetap saat EA di-update, ganti timeframe, atau MT5 restart. Status kembali ke input `TS_Enable` (default OFF) kalau input EA diubah atau EA dilepas lalu dipasang lagi. |
| **HISTORY: ON / OFF** | Menampilkan atau menyembunyikan panel history di sebelah kanan kartu info. Isinya trade yang sudah ditutup **hari ini** (hari server broker), terbaru di atas, maksimal `History_Rows` baris (default 10). Per baris: jam tutup (jam PC), simbol (kalau `TodayAllSymbols` ON), arah posisi, lot, harga entry → exit, P/L bersih (termasuk swap dan komisi), dan penyebab tutup: `TP`, `SL`, `SO` (stop out), `manual`, atau `EA` (termasuk CLOSE ALL dan PARTIAL dari EA ini). Partial close tampil sebagai baris sendiri. Di bawahnya ada total P/L, jumlah menang/kalah, dan winrate. Data diperbarui saat ada trade tutup baru, paling lambat 10 detik. Hijau = ON. Statusnya tersimpan seperti TRAIL; awalnya dari input `History_Default` (default OFF). |
| **PARTIAL** + kotak isian | Menutup sebagian posisi. Isi kotaknya dengan `50%` untuk menutup 50% dari **setiap** posisi, atau `0.05` untuk menutup **total** 0,05 lot mulai dari posisi yang paling untung. Koma juga boleh. Ketik lalu tekan Enter; isian yang tidak valid kembali ke nilai sebelumnya. Volume dibulatkan ke bawah ke step lot, dan posisi yang terlalu kecil untuk dibagi dilewati. Ada konfirmasi berisi rincian per posisi dan perkiraan P/L yang dikunci. Kalau `Partial_ThenBE` ON (default), sisa posisi langsung di-SET BE. Nilai isian tetap tersimpan seperti TRAIL. Nilai awal diatur lewat input `Partial_Default`. |
| **SET BE** | Menggeser SL **sekarang** ke titik impas, tanpa menunggu untung ≥ `BE_Trigger`. Dihitung per arah (BUY / SELL). Untuk 1 posisi, SL ditaruh di harga entry ditambah swap dan komisi masuk, lalu ditambah `BE_Buffer`. Untuk lebih dari 1 posisi searah, SL ditaruh di **titik impas gabungan**: harga di mana total P/L semua posisi itu = 0, jadi rugi posisi yang minus ikut ditanggung posisi yang plus. Semua posisi arah itu diberi SL yang sama. Ada konfirmasi yang menampilkan harganya. SL yang sudah lebih ketat tidak diubah. Kalau harga belum melewati titik impas, tombol menampilkan harga yang harus dicapai dulu. Hanya muncul kalau ada posisi. |
| **CLOSE ALL (n)** | Menutup semua posisi (dan pending kalau diatur) dengan konfirmasi. Hanya muncul kalau ada yang bisa ditutup. |

## Update

Klik tombol **UPDATE EA** di chart (paling kiri di baris tombol, di atas kartu info kiri bawah), lalu pilih **Yes**. Jendela `update.bat` terbuka dan menjalankan pull lalu compile. Bisa juga klik dua kali `update.bat` di folder repo.

Kalau compile sukses, EA di chart dimuat ulang ke versi baru dalam 1–2 detik. Input yang sudah diatur tetap, dan posisi serta order tidak disentuh. Kalau compile gagal, EA di chart tetap versi lama dan log error ditampilkan.

Cara reload-nya: compile dari command line **tidak** membuat MT5 memuat ulang EA yang sedang jalan, karena hanya compile dari MetaEditor yang memicu reload. Jadi setelah compile sukses, `update.bat` menaruh file tanda `MQL5\Files\tuai-mt5-ea.reload`. EA (v2.80+) melihat file itu lalu memuat ulang dirinya sendiri: template chart disimpan ke `Profiles\Templates\tuai-mt5-ea-reload.tpl`, lalu diterapkan lagi. Kalau reload otomatis gagal, muncul alert. Dalam kasus itu, buka `TPSL_Sound.mq5` di MetaEditor lalu tekan **F7**.

Bagian atas `update.bat`, sampai blok `git pull`, jangan diubah. `git pull` bisa menimpa `update.bat` yang sedang berjalan, dan cmd melanjutkan membaca dari posisi byte yang sama di file baru.

Jangan edit file langsung di folder ini di PC trading: `git pull --ff-only` akan menolak kalau ada perubahan lokal. Perubahan masuk lewat repo.

## Riwayat versi

Ada di header `TPSL_Sound.mq5`, mulai v2.40:

- **v2.40**: label garis harga tidak menimpa kartu info atau tombol CLOSE ALL, dan tidak saling tumpuk.
- **v2.50**: rem harian. Rugi floating yang lewat batas hanya memunculkan peringatan. Kunci aktif kalau rugi yang sudah ditutup mencapai batas. CLOSE ALL tidak pernah dihalangi.
- **v2.60**: tombol UPDATE EA di chart untuk pull dan compile tanpa keluar dari MT5. Butuh **Allow DLL imports**.
- **v2.70**: tombol TRAIL ON/OFF untuk menyalakan atau mematikan trailing stop langsung dari chart.
- **v2.80**: setelah UPDATE EA, EA memuat ulang dirinya sendiri ke versi baru. Sebelumnya compile lewat `update.bat` tidak me-reload EA di chart.
- **v2.90**: kartu info pindah ke pojok kiri bawah, dan baris tombol pindah ke atas kartu.
- **v2.91**: perbaikan teks kartu yang hilang tertutup latar setelah reload. Objek EA tidak lagi ikut tersimpan di template reload, dan objek sisa template dibuang saat EA mulai.
- **v3.00**: tombol SET BE untuk SL impas instan, dengan titik impas gabungan kalau lebih dari 1 posisi searah.
- **v3.10**: tombol PARTIAL dengan kotak isian persen atau lot, dan SET BE otomatis untuk sisa posisi. Tombol kini dua baris: aksi posisi di atas, pengaturan di bawah.
- **v3.20**: tombol HISTORY untuk menampilkan panel history trade yang sudah ditutup hari ini. Panelnya terpisah dari kartu info, di sebelah kanan kartu. Label garis harga tidak menimpa panel ini.
- **v3.21**: perbaikan compile error `variable already defined` (parameter `ask` di `SetBE` bentrok dengan variabel harga Ask). Bug ini muncul sejak v3.10 dan membuat v3.10–v3.20 gagal compile.
- **v3.22**: auto breakeven hanya **sekali per posisi**. Setelah SL pernah sampai titik impas (otomatis, oleh trailing, atau lewat SET BE), EA tidak memaksanya lagi, jadi SL boleh dilonggarkan manual. Sebelumnya, selama untung ≥ `BE_Trigger`, SL yang digeser manual ke luar titik impas dikembalikan ke BE dalam 1 detik. Trailing yang ON tetap mengetatkan SL.
- **v3.23**: running P/L di seksi HARI INI kartu info. Baris `P/L` diganti nama jadi `P/L tutup` (P/L yang sudah ditutup hari ini, termasuk swap dan komisi), dan `P/L (Rp)` jadi `Rp tutup`. Baris baru `Running` = P/L tutup + floating posisi yang masih terbuka, dengan persen terhadap balance awal hari dan progres target harian, sama seperti hitungan rem harian. Baris `Rp running` menampilkannya dalam rupiah kalau `IDR_Rate` > 0. Keduanya hanya muncul kalau ada posisi terbuka (cakupan ikut `TodayAllSymbols`); tanpa posisi, running sama dengan P/L tutup. Warna emas kalau running sudah mencapai target, artinya target tercapai kalau semua posisi ditutup sekarang.
- **v3.24**: tombol **AUTO BE ON/OFF** di baris bawah, di antara UPDATE EA dan TRAIL. Auto breakeven (`BE_Enable`) dan trailing stop (`TS_Enable`) sekarang awalnya **OFF**, lalu dinyalakan lewat tombolnya masing-masing. Status kedua tombol tersimpan per simbol dan akun. Catatan: EA yang sudah menempel lalu di-update lewat UPDATE EA tetap memakai input lamanya. Akibatnya AUTO BE mulai ON (input lama `BE_Enable` = true), dan TRAIL tetap pada status terakhirnya. Matikan sekali lewat tombolnya, dan status OFF itu akan tersimpan. EA yang dipasang baru akan langsung OFF, kecuali input dimuat dari file `.set` lama.
- **v3.25**: baris `Floating` di seksi AKUN kartu info, tepat di bawah `Posisi`. Isinya total floating posisi **simbol chart ini** (profit + swap, sama dengan angka di label garis entry). Angka dalam kurung di baris `Equity` tetap floating **seluruh akun**. Kalau ada lebih dari 1 posisi, di bawahnya muncul rincian per posisi, urut dari yang paling lama, misalnya `SELL 0.01   @3689.59  +$2.29`. Maksimal `Card_PosRows` baris (default 5); sisanya digabung jadi baris `+n lainnya`. Isi `Card_PosRows` = 0 untuk menampilkan totalnya saja.
- **v3.26**: kartu info disusun ulang supaya tiap angka hanya muncul sekali.
  - **AKUN** hanya berisi `Balance` dan `Equity`, tanpa floating dalam kurung.
  - Seksi baru **POSISI \<simbol\>** muncul kalau ada posisi. Isinya satu baris per posisi (`SELL 0.01  @3689.59  +$5.44`), lalu `Total` kalau posisinya lebih dari 1, lalu `Ke TP` dan `Ke SL`. Jumlah posisi dan total lot tampil di kanan judul seksi. Baris `Posisi` dan `Floating` dari v3.25 dihapus.
  - **HARI INI** sekarang 3 baris. `Tutup` dan `Running` masing-masing berisi $, %, dan Rp dalam kolom yang lurus. Jumlah trade dan target harian pindah ke kanan judul seksi (`2 trade | target 3%`), diikuti `TERCAPAI` berwarna emas kalau target tercapai. Baris `Rp tutup`, `Rp running`, dan `Trade` dihapus. Baris `Batas rugi` tidak berubah.
