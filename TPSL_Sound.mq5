//+------------------------------------------------------------------+
//| TPSL_Sound.mq5  v3.26  (TAN_CUSTOM_CHART)                         |
//| - Geser chart bebas atas-bawah (Shift + drag, bisa diatur)        |
//| - Suara saat posisi kena TP / SL / Stop Out                       |
//| - Suara saat TP/SL posisi digeser                                 |
//| - SL/TP otomatis untuk pending order (opsional juga posisi)       |
//| - Auto Breakeven + Trailing Stop (hanya mengetatkan SL)           |
//| - Info P/L, risk & R:R di garis posisi dan pending order          |
//| - Harga ditulis di label garis entry / pending / SL / TP (v2.10)  |
//| - Panel kanan atas jadi kartu + Balance & Equity (v2.20)          |
//| - P/L hari ini juga dalam rupiah, kurs tetap (v2.30)              |
//| - Label garis tidak menimpa kartu & tidak saling tumpuk (v2.40)   |
//| - Rugi floating = peringatan; kunci hanya dari rugi tutup (v2.50) |
//| - Tombol UPDATE EA: git pull + compile langsung dari chart (v2.60)|
//| - Tombol TRAIL ON/OFF untuk trailing stop dari chart (v2.70)      |
//| - UPDATE EA memuat ulang EA otomatis setelah compile (v2.80)      |
//| - Kartu info di kiri bawah, baris tombol di atasnya (v2.90)       |
//| - Fix: teks kartu tertutup latar setelah reload (v2.91)           |
//| - Tombol SET BE: SL ke titik impas, gabungan kalau >1 (v3.00)     |
//| - Tombol PARTIAL: tutup sebagian, isian persen atau lot (v3.10)   |
//| - Tombol HISTORY: panel trade tutup hari ini, kanan kartu (v3.20) |
//| - Fix: compile error nama variabel ganda di SET BE (v3.21)        |
//| - Auto BE sekali per posisi; SL boleh dilonggarkan manual (v3.22) |
//| - Running P/L hari ini: P/L tutup + floating posisi (v3.23)       |
//| - Tombol AUTO BE ON/OFF; auto BE & trailing awalnya OFF (v3.24)   |
//| - Kartu: floating simbol ini + rincian per posisi (v3.25)         |
//| - Kartu: seksi POSISI, HARI INI ringkas $ % Rp (v3.26)            |
//| - Untung/rugi di garis SL & TP kalau tersentuh                    |
//| - P/L hari ini + progres target harian                            |
//| - Rem harian: kunci entry baru saat batas rugi / target tercapai  |
//| - Spread, hitung mundur candle, hitung mundur berita penting      |
//| - Sesi pasar aktif (Asia/London/NY) + sesi berikutnya & jamnya    |
//| - Tombol CLOSE ALL (dengan konfirmasi Yes/No)                     |
//| Pasang di SATU chart saja, yaitu chart simbol yang ditradingkan.  |
//+------------------------------------------------------------------+
#property copyright   "Tan"
#property version     "3.26"
#property description "TAN_CUSTOM_CHART: suara TP/SL, SL/TP otomatis, auto BE & trailing (tombol ON/OFF), Set BE, Partial, info P/L & risk, history hari ini, rem harian, berita, Close All, Update EA."

#include <Trade\Trade.mqh>

// hanya untuk tombol UPDATE EA (menjalankan update.bat); dipanggil hanya kalau 'Allow DLL imports' dicentang
#import "shell32.dll"
long ShellExecuteW(long hwnd, string lpOperation, string lpFile, string lpParameters, string lpDirectory, int nShowCmd);
#import

enum ENUM_PAN_MODE
  {
   PAN_OFF   = 0,   // Mati
   PAN_SHIFT = 1,   // Shift + drag
   PAN_CTRL  = 2,   // Ctrl + drag
   PAN_FREE  = 3    // Drag biasa (bisa bentrok dengan alat gambar)
  };

input group "Geser chart bebas (atas-bawah)"
input ENUM_PAN_MODE PanMode = PAN_SHIFT;    // Cara menggeser chart ke atas/bawah

input group "Suara"
input string SoundTP       = "ok.wav";      // Suara saat TP (file di folder MT5\Sounds)
input string SoundSL       = "timeout.wav"; // Suara saat SL / Stop Out
input bool   ShowAlert     = false;         // Tampilkan popup Alert juga
input bool   SendPush      = false;         // Kirim push ke HP (isi MetaQuotes ID dulu)
input bool   SoundOnModify = true;          // Bunyi saat TP/SL posisi digeser
input string SoundModify   = "expert.wav";  // Suara saat TP/SL digeser

input group "SL/TP otomatis (hanya simbol chart ini)"
input bool   AutoSLTP_Pending   = true;     // Pasang SL/TP awal ke pending order
input bool   AutoSLTP_Positions = false;    // Pasang juga ke posisi market (one-click BUY/SELL)
input double AutoSL_Distance    = 3.0;      // Jarak SL dari harga entry (harga, 3.0 = $3; 0 = tidak)
input double AutoTP_Distance    = 2.0;      // Jarak TP dari harga entry (harga, 2.0 = $2; 0 = tidak)

input group "Info P/L di chart (hanya simbol chart ini)"
input bool   ShowPL      = true;            // Tampilkan ringkasan akun di kartu info (pojok kiri bawah)
input bool   ShowPLLine  = true;            // Tulis P/L, risk & R:R di samping garis posisi / pending
input bool   ShowSLTPLine = true;           // Tulis untung/rugi di garis SL & TP kalau tersentuh
input bool   ShowLinePrice = true;          // Tulis harga di label garis entry / pending / SL / TP
input int    PL_FontSize = 10;              // Ukuran huruf
input color  PL_ColorUp  = clrLime;         // Warna saat plus
input color  PL_ColorDn  = clrTomato;       // Warna saat minus
input bool   ShowToday       = true;        // Tampilkan P/L hari ini (tutup, termasuk komisi & swap) + running
input bool   TodayAllSymbols = true;        // true = semua simbol di akun, false = hanya simbol chart ini
input double DailyTargetPct  = 3.0;         // Target harian (% balance awal hari; 0 = tanpa target)
input double IDR_Rate        = 14000;       // Kurs rupiah untuk P/L hari ini (0 = tidak ditampilkan)

input group "Kartu info (pojok kiri bawah)"
input color  Card_BgColor     = C'20,24,32';    // Warna latar kartu
input color  Card_BorderColor = C'58,66,80';    // Warna garis tepi & pemisah
input color  Card_HeaderColor = C'110,124,145'; // Warna judul seksi (AKUN, HARI INI, PASAR)
input color  Card_KeyColor    = C'140,148,160'; // Warna nama baris
input color  Card_TextColor   = C'225,228,234'; // Warna nilai netral
input int    Card_PosRows     = 5;              // Seksi POSISI di kartu: maks baris per posisi (0 = hanya total)

input group "Rem harian"
input bool   Guard_Enable       = true;     // Aktifkan rem harian
input double Guard_MaxLossPct   = 2.0;      // Kunci kalau rugi yg SUDAH DITUTUP hari ini mencapai -X%; floating lewat batas = peringatan saja (0 = off)
input bool   Guard_StopAtTarget = true;     // Kunci juga kalau target harian (DailyTargetPct) tercapai
input int    Guard_MaxTrades    = 0;        // Kunci kalau trade tutup hari ini >= ini (0 = off)
input int    Guard_MaxLosses    = 0;        // Kunci kalau trade rugi hari ini >= ini (0 = off)
input bool   Guard_Block        = true;     // true = entry baru ditutup/dihapus otomatis; false = peringatan saja

input group "Info pasar"
input bool   ShowSpreadCandle = true;       // Tampilkan spread & hitung mundur candle
input double Spread_Warn      = 0.30;       // Spread dianggap lebar kalau >= ini ($)
input bool   ShowNews         = true;       // Tampilkan hitung mundur berita berdampak tinggi
input string News_Currency    = "USD";      // Mata uang berita
input int    News_AlertMin    = 5;          // Bunyi X menit sebelum berita (0 = tanpa bunyi)
input string News_Sound       = "alert.wav";// Suara peringatan berita
input bool   ShowSessions     = true;       // Tampilkan sesi aktif & sesi berikutnya (Asia, London, NY)

input group "Tombol Close All"
input bool   ShowCloseAll        = true;    // Tampilkan tombol CLOSE ALL di chart
input bool   CloseAll_AllSymbols = false;   // false = hanya simbol chart ini, true = semua simbol
input bool   CloseAll_Pending    = false;   // Ikut hapus pending order
input bool   CloseAll_Confirm    = true;    // Minta konfirmasi Yes/No sebelum menutup
input int    CloseAll_Deviation  = 50;      // Slippage maksimum (point; 50 = $0.50 di XAUUSD)

input group "Tombol Update EA"
input bool   ShowUpdateBtn       = true;    // Tombol UPDATE EA: git pull + compile (butuh 'Allow DLL imports')

input group "Tombol Partial"
input bool   ShowPartialBtn      = true;    // Tombol PARTIAL + kotak isian persen/lot di chart
input string Partial_Default     = "50%";   // Nilai awal: "50%" = tutup 50% tiap posisi, "0.05" = tutup total 0.05 lot
input bool   Partial_ThenBE      = true;    // Setelah PARTIAL, sisa posisi langsung SET BE

input group "Panel history (kanan kartu info)"
input bool   ShowHistoryBtn      = true;    // Tombol HISTORY ON/OFF: panel trade yang sudah ditutup hari ini
input bool   History_Default     = false;   // Status awal panel history (bisa diubah lewat tombol HISTORY)
input int    History_Rows        = 10;      // Jumlah baris trade maksimal di panel (1..50, terbaru di atas)

input group "Auto Breakeven + Trailing (hanya simbol chart ini)"
input bool   BE_Enable     = false;         // Aktifkan auto breakeven (status awal; bisa diubah lewat tombol AUTO BE). Sekali per posisi
input bool   ShowAutoBEBtn = true;          // Tampilkan tombol AUTO BE ON/OFF di chart
input double BE_Trigger    = 1.5;           // Pindah SL ke entry saat harga sudah untung >= ini ($1.5)
input double BE_Buffer     = 0.10;          // SL = entry + buffer, untuk menutup komisi ($0.10)
input bool   ShowBEBtn     = true;          // Tombol SET BE: SL ke titik impas sekarang (gabungan kalau >1 posisi searah)
input bool   TS_Enable     = false;         // Aktifkan trailing stop (status awal; bisa diubah lewat tombol TRAIL)
input bool   ShowTrailBtn  = true;          // Tampilkan tombol TRAIL ON/OFF di chart
input double TS_Start      = 3.0;           // Trailing mulai saat harga sudah untung >= ini ($3)
input double TS_Distance   = 1.5;           // Jarak SL di belakang harga saat trailing ($1.5)
input double TS_Step       = 0.20;          // SL baru dikirim hanya kalau maju minimal ini ($0.20)
input bool   BE_ManualOnly = true;          // Hanya posisi yang dibuka manual (bukan EA/n8n/MCP)
input string BE_Sound      = "news.wav";    // Suara saat breakeven terpasang ("" = tanpa suara)

#define PFX       "TPSLPL_"
#define PFX_POS   "TPSLPL_pos_"
#define PFX_ORD   "TPSLPL_ord_"
#define PFX_SL    "TPSLPL_sl_"
#define PFX_TP    "TPSLPL_tp_"
#define BTN_CLOSE "TPSLPL_btn_close"
#define BTN_UPDATE "TPSLPL_btn_update"
#define BTN_TRAIL  "TPSLPL_btn_trail"
#define BTN_AUTOBE "TPSLPL_btn_autobe"
#define BTN_BE     "TPSLPL_btn_be"
#define BTN_PARTIAL  "TPSLPL_btn_partial"
#define EDIT_PARTIAL "TPSLPL_edit_partial"
#define BTN_HIST   "TPSLPL_btn_hist"
#define PFX_HIST   "TPSLPL_hist_"            // semua objek panel history
#define RELOAD_MARK "tuai-mt5-ea.reload"     // dibuat update.bat di MQL5\Files setelah compile sukses
#define RELOAD_TPL  "tuai-mt5-ea-reload"     // template sementara untuk memuat ulang EA

CTrade trade;
ulong  g_done[];       // tiket yang sudah diurus SL/TP otomatis (berhasil atau menyerah)
ulong  g_tryTicket[];  // tiket yang gagal dimodifikasi
int    g_tryCount[];   // jumlah percobaan per tiket
bool   g_warnedAlgo = false;

double   g_todayPL     = 0;      // P/L tertutup hari ini (profit + swap + komisi + fee)
double   g_todayPct    = 0;      // dalam % balance awal hari
int      g_todayTrades = 0;      // jumlah penutupan posisi hari ini
int      g_todayLosses = 0;      // jumlah penutupan yang rugi hari ini
bool     g_todayDirty  = true;   // perlu dihitung ulang
datetime g_todayCalcAt = 0;
datetime g_dayStart    = 0;      // awal hari (jam server broker)

uint     g_selfModUntil = 0;     // GetTickCount(): sampai kapan perubahan SL dianggap buatan EA (tanpa bunyi)
uint     g_betsCooldown = 0;     // jeda setelah gagal geser SL
bool     g_tsOn         = false; // trailing stop aktif (awal dari TS_Enable, diubah lewat tombol TRAIL)
bool     g_beOn         = false; // auto breakeven aktif (awal dari BE_Enable, diubah lewat tombol AUTO BE)
bool     g_partPct      = true;  // PARTIAL: true = persen tiap posisi, false = total lot
double   g_partVal      = 50;    // PARTIAL: persen (1..100) atau lot
uint     g_pendingBEAt  = 0;     // GetTickCount(): SET BE otomatis setelah PARTIAL mulai saat ini (0 = tidak ada)
datetime g_beCleanAt    = 0;     // TimeLocal() terakhir membersihkan tanda BE posisi yang sudah tutup
bool     g_histOn       = false; // panel history tampil (awal dari History_Default, diubah lewat tombol HISTORY)
bool     g_histDirty    = true;  // data panel history perlu dihitung ulang (ada deal baru)
datetime g_histCalcAt   = 0;     // TimeLocal() saat data history terakhir dihitung
datetime g_histDay      = 0;     // g_dayStart yang dipakai hitungan history terakhir
int      g_histVer      = 0;     // naik tiap data history dihitung ulang -> panel digambar ulang

bool     g_locked   = false;     // rem harian aktif
int      g_lockCode = 0;         // 1 rugi, 2 target, 3 jumlah trade, 4 trade rugi
datetime g_lockTime = 0;         // jam server saat terkunci
datetime g_lockDay  = 0;         // hari server saat terkunci
bool     g_warnLoss = false;     // rugi tutup + floating lewat batas selagi posisi terbuka -> peringatan saja

datetime g_newsTime      = 0;    // jam server berita penting berikutnya
string   g_newsName      = "";
int      g_newsMore      = 0;    // berita lain di jam yang sama
bool     g_newsOk        = false;
datetime g_newsFetchedAt = 0;
datetime g_newsAlerted   = 0;

bool     g_panActive   = false;  // sedang menggeser chart atas-bawah
int      g_panLastY    = 0;
uint     g_lastChartUpd = 0;     // pembatas refresh label saat chart digeser

string   g_sesName[3] = {"Asia", "London", "NY"};
string   g_dayName[7] = {"Min", "Sen", "Sel", "Rab", "Kam", "Jum", "Sab"};

//====================================================================
//  UTIL
//====================================================================
bool IsManual(const long reason)
  {
   return(reason == POSITION_REASON_CLIENT || reason == POSITION_REASON_MOBILE || reason == POSITION_REASON_WEB);
  }

bool IsManualOrder(const long reason)
  {
   return(reason == ORDER_REASON_CLIENT || reason == ORDER_REASON_MOBILE || reason == ORDER_REASON_WEB);
  }

bool TradeAllowed()
  {
   return(TerminalInfoInteger(TERMINAL_TRADE_ALLOWED) && MQLInfoInteger(MQL_TRADE_ALLOWED));
  }

string Money(const double v)
  {
   double r = NormalizeDouble(v, 2);
   string s = (r > 0 ? "+" : (r < 0 ? "-" : ""));
   string ccy = AccountInfoString(ACCOUNT_CURRENCY);
   if(ccy == "USD")
      return(s + "$" + DoubleToString(MathAbs(r), 2));
   return(s + DoubleToString(MathAbs(r), 2) + " " + ccy);
  }

string Signed(const double v, const int digits)
  {
   double r = NormalizeDouble(v, digits);
   return((r > 0 ? "+" : (r < 0 ? "-" : "")) + DoubleToString(MathAbs(r), digits));
  }

color PLColor(const double v)
  {
   double r = NormalizeDouble(v, 2);
   return(r > 0 ? PL_ColorUp : (r < 0 ? PL_ColorDn : clrSilver));
  }

// harga dengan jumlah desimal simbol chart ini
string PriceText(const double p)
  {
   return(DoubleToString(p, (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS)));
  }

// nama jenis pending order
string PendingName(const ENUM_ORDER_TYPE type)
  {
   switch(type)
     {
      case ORDER_TYPE_BUY_LIMIT:
         return("BUY LIMIT");
      case ORDER_TYPE_SELL_LIMIT:
         return("SELL LIMIT");
      case ORDER_TYPE_BUY_STOP:
         return("BUY STOP");
      case ORDER_TYPE_SELL_STOP:
         return("SELL STOP");
      case ORDER_TYPE_BUY_STOP_LIMIT:
         return("BUY STOP LIMIT");
      case ORDER_TYPE_SELL_STOP_LIMIT:
         return("SELL STOP LIMIT");
      default:
         break;
     }
   return("PENDING");
  }

// selisih jam server broker dengan jam PC (detik, dibulatkan ke menit)
long ServerOffset()
  {
   return((long)MathRound((double)(TimeTradeServer() - TimeLocal()) / 60.0) * 60);
  }

// jam server -> "HH:MM" jam PC (WIB)
string LocalHHMM(const datetime serverTime)
  {
   return(TimeToString((datetime)(serverTime - ServerOffset()), TIME_MINUTES));
  }

string Dur(long s)
  {
   if(s < 0)
      s = -s;
   if(s < 60)
      return(IntegerToString(s) + "dtk");
   if(s < 3600)
      return(IntegerToString(s / 60) + "mnt");
   if(s >= 86400)
      return(IntegerToString(s / 86400) + "hr " + IntegerToString((s % 86400) / 3600) + "j");
   long m = (s % 3600) / 60;
   return(IntegerToString(s / 3600) + "j" + (m > 0 ? IntegerToString(m) + "mnt" : ""));
  }

string MMSS(const long s)
  {
   int h = (int)(s / 3600), m = (int)((s % 3600) / 60), sec = (int)(s % 60);
   if(h > 0)
      return(StringFormat("%d:%02d:%02d", h, m, sec));
   return(StringFormat("%d:%02d", m, sec));
  }

//====================================================================
//  SL/TP OTOMATIS
//====================================================================
bool IsDone(const ulong t)
  {
   for(int i = 0; i < ArraySize(g_done); i++)
      if(g_done[i] == t)
         return(true);
   return(false);
  }

void MarkDone(const ulong t)
  {
   int n = ArraySize(g_done);
   ArrayResize(g_done, n + 1);
   g_done[n] = t;
  }

int AddTry(const ulong t)
  {
   for(int i = 0; i < ArraySize(g_tryTicket); i++)
      if(g_tryTicket[i] == t)
         return(++g_tryCount[i]);
   int n = ArraySize(g_tryTicket);
   ArrayResize(g_tryTicket, n + 1);
   ArrayResize(g_tryCount, n + 1);
   g_tryTicket[n] = t;
   g_tryCount[n]  = 1;
   return(1);
  }

void Finish(const ulong t, const bool ok, const string what, const double sl, const double tp, const int digits)
  {
   if(ok)
     {
      MarkDone(t);
      PrintFormat("SL/TP otomatis dipasang ke %s #%I64u | SL %s | TP %s", what, t,
                  DoubleToString(sl, digits), DoubleToString(tp, digits));
     }
   else
     {
      int n = AddTry(t);
      PrintFormat("Gagal pasang SL/TP otomatis ke %s #%I64u (percobaan %d): %u %s", what, t, n,
                  trade.ResultRetcode(), trade.ResultRetcodeDescription());
      if(n >= 3)
         MarkDone(t);   // menyerah setelah 3x, jangan spam broker
     }
  }

void ApplyAutoSLTP()
  {
   if(!AutoSLTP_Pending && !AutoSLTP_Positions)
      return;
   if(AutoSL_Distance <= 0 && AutoTP_Distance <= 0)
      return;

   if(!TradeAllowed())
     {
      if(!g_warnedAlgo)
         Print("Fitur otomatis butuh tombol Algo Trading menyala + 'Allow Algo Trading' di properti EA.");
      g_warnedAlgo = true;
      return;
     }
   g_warnedAlgo = false;

   int digits = (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS);

//--- pending order
   if(AutoSLTP_Pending)
      for(int i = OrdersTotal() - 1; i >= 0; i--)
        {
         ulong t = OrderGetTicket(i);
         if(t == 0 || IsDone(t))
            continue;
         if(OrderGetString(ORDER_SYMBOL) != _Symbol)
            continue;

         ENUM_ORDER_TYPE type = (ENUM_ORDER_TYPE)OrderGetInteger(ORDER_TYPE);
         bool isBuy  = (type == ORDER_TYPE_BUY_LIMIT  || type == ORDER_TYPE_BUY_STOP  || type == ORDER_TYPE_BUY_STOP_LIMIT);
         bool isSell = (type == ORDER_TYPE_SELL_LIMIT || type == ORDER_TYPE_SELL_STOP || type == ORDER_TYPE_SELL_STOP_LIMIT);
         if(!isBuy && !isSell)
            continue;   // order market yang sedang diproses, bukan pending

         double sl = OrderGetDouble(ORDER_SL);
         double tp = OrderGetDouble(ORDER_TP);
         bool needSL = (sl == 0.0 && AutoSL_Distance > 0);
         bool needTP = (tp == 0.0 && AutoTP_Distance > 0);
         if(!needSL && !needTP)
           {
            MarkDone(t);
            continue;
           }

         double price     = OrderGetDouble(ORDER_PRICE_OPEN);
         double stoplimit = OrderGetDouble(ORDER_PRICE_STOPLIMIT);
         double entry     = (type == ORDER_TYPE_BUY_STOP_LIMIT || type == ORDER_TYPE_SELL_STOP_LIMIT) ? stoplimit : price;

         double newSL = sl, newTP = tp;
         if(needSL)
            newSL = NormalizeDouble(isBuy ? entry - AutoSL_Distance : entry + AutoSL_Distance, digits);
         if(needTP)
            newTP = NormalizeDouble(isBuy ? entry + AutoTP_Distance : entry - AutoTP_Distance, digits);

         ENUM_ORDER_TYPE_TIME tt  = (ENUM_ORDER_TYPE_TIME)OrderGetInteger(ORDER_TYPE_TIME);
         datetime             exp = (datetime)OrderGetInteger(ORDER_TIME_EXPIRATION);

         bool ok = trade.OrderModify(t, price, newSL, newTP, tt, exp, stoplimit);
         Finish(t, ok, "order", newSL, newTP, digits);
        }

//--- posisi market (opsional)
   if(AutoSLTP_Positions)
      for(int i = PositionsTotal() - 1; i >= 0; i--)
        {
         ulong t = PositionGetTicket(i);
         if(t == 0 || IsDone(t))
            continue;
         if(PositionGetString(POSITION_SYMBOL) != _Symbol)
            continue;

         double sl = PositionGetDouble(POSITION_SL);
         double tp = PositionGetDouble(POSITION_TP);
         bool needSL = (sl == 0.0 && AutoSL_Distance > 0);
         bool needTP = (tp == 0.0 && AutoTP_Distance > 0);
         if(!needSL && !needTP)
           {
            MarkDone(t);
            continue;
           }

         double entry = PositionGetDouble(POSITION_PRICE_OPEN);
         bool   isBuy = (PositionGetInteger(POSITION_TYPE) == POSITION_TYPE_BUY);

         double newSL = sl, newTP = tp;
         if(needSL)
            newSL = NormalizeDouble(isBuy ? entry - AutoSL_Distance : entry + AutoSL_Distance, digits);
         if(needTP)
            newTP = NormalizeDouble(isBuy ? entry + AutoTP_Distance : entry - AutoTP_Distance, digits);

         bool ok = trade.PositionModify(t, newSL, newTP);
         Finish(t, ok, "posisi", newSL, newTP, digits);
        }
  }

//====================================================================
//  AUTO BREAKEVEN + TRAILING
//  Auto BE hanya SEKALI per posisi: begitu SL pernah sampai titik impas
//  (otomatis, oleh trailing, atau lewat tombol SET BE) posisi ditandai dan BE
//  tidak dipaksakan lagi -> sesudahnya SL boleh dilonggarkan manual. Tanda
//  disimpan di Global Variable per tiket (bertahan saat EA di-reload) dan
//  dibersihkan setelah posisinya tutup. Trailing (kalau ON) tetap mengetatkan.
//  Auto BE dan trailing dinyalakan / dimatikan terpisah lewat tombol AUTO BE
//  dan TRAIL (status awal dari input BE_Enable & TS_Enable, default OFF).
//====================================================================
string BEDoneGV(const ulong t)
  {
   return("TPSL_BED_" + IntegerToString((long)t));
  }

bool BEDone(const ulong t)
  {
   return(GlobalVariableCheck(BEDoneGV(t)));
  }

void MarkBEDone(const ulong t)
  {
   GlobalVariableSet(BEDoneGV(t), (double)TimeCurrent());   // nilai = waktu ditandai
  }

// hapus tanda BE milik posisi yang sudah tutup (dipanggil tiap menit dari OnTimer)
void CleanBEDone()
  {
   if(!TerminalInfoInteger(TERMINAL_CONNECTED))
      return;   // daftar posisi belum tentu lengkap
   for(int i = GlobalVariablesTotal() - 1; i >= 0; i--)
     {
      string name = GlobalVariableName(i);
      if(StringFind(name, "TPSL_BED_") != 0)
         continue;
      ulong t = (ulong)StringToInteger(StringSubstr(name, 9));
      if(PositionSelectByTicket(t))
         continue;   // posisi masih ada
      if(TimeCurrent() - (datetime)GlobalVariableGet(name) > 600)   // jaga-jaga: baru dihapus 10 menit setelah ditandai
         GlobalVariableDel(name);
     }
  }

void ManageBETS()
  {
   if(!g_beOn && !g_tsOn)
      return;
   if(GetTickCount() < g_betsCooldown)
      return;
   if(!TradeAllowed())
      return;

   int    digits  = (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS);
   double point   = SymbolInfoDouble(_Symbol, SYMBOL_POINT);
   double minDist = (SymbolInfoInteger(_Symbol, SYMBOL_TRADE_STOPS_LEVEL) + 1) * point;
   double bid     = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   double ask     = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   if(bid <= 0 || ask <= 0)
      return;

   for(int i = PositionsTotal() - 1; i >= 0; i--)
     {
      ulong t = PositionGetTicket(i);
      if(t == 0 || PositionGetString(POSITION_SYMBOL) != _Symbol)
         continue;
      if(BE_ManualOnly && !IsManual(PositionGetInteger(POSITION_REASON)))
         continue;

      bool   isBuy = (PositionGetInteger(POSITION_TYPE) == POSITION_TYPE_BUY);
      double entry = PositionGetDouble(POSITION_PRICE_OPEN);
      double sl    = PositionGetDouble(POSITION_SL);
      double tp    = PositionGetDouble(POSITION_TP);
      double cur   = isBuy ? bid : ask;                    // harga penutupan posisi
      double gain  = isBuy ? cur - entry : entry - cur;    // untung dalam harga

      double target = 0;       // SL yang diinginkan (0 = belum ada)
      bool   isBE   = false;
      bool   beHit  = (g_beOn && gain >= BE_Trigger);      // syarat auto BE terpenuhi (tombol AUTO BE ON)

      if(beHit && !BEDone(t))   // sudah pernah BE -> tidak dipaksa lagi (SL boleh dilonggarkan manual)
        {
         target = isBuy ? entry + BE_Buffer : entry - BE_Buffer;
         isBE   = true;
        }
      if(g_tsOn && gain >= TS_Start)   // trailing OFF: SL yang sudah digeser tetap di tempatnya
        {
         double ts = isBuy ? cur - TS_Distance : cur + TS_Distance;
         if(target == 0 || (isBuy ? ts > target : ts < target))
           {
            target = ts;
            isBE   = false;
           }
        }
      if(target == 0)
         continue;

      // patuhi jarak minimum dari harga (stops level broker)
      if(isBuy)
         target = MathMin(target, bid - minDist);
      else
         target = MathMax(target, ask + minDist);
      target = NormalizeDouble(target, digits);

      // hanya MENGETATKAN SL, tidak pernah melonggarkan
      double step    = isBE ? point : MathMax(TS_Step, point);
      bool   improve = (sl == 0.0) || (isBuy ? target >= sl + step : target <= sl - step);
      if(!improve)
        {
         if(beHit)
            MarkBEDone(t);   // SL sudah di / melewati titik impas -> BE dianggap tercapai
         continue;
        }

      g_selfModUntil = GetTickCount() + 2000;   // supaya suara "TP/SL digeser" tidak bunyi
      if(trade.PositionModify(t, target, tp))
        {
         if(beHit)
            MarkBEDone(t);   // BE atau trailing (yang pasti melewati titik impas) sudah terpasang
         PrintFormat("%s #%I64u: SL -> %s (untung %s)", isBE ? "Breakeven" : "Trailing", t,
                     DoubleToString(target, digits), DoubleToString(gain, digits));
         if(isBE && BE_Sound != "")
            PlaySound(BE_Sound);
        }
      else
        {
         PrintFormat("Gagal geser SL #%I64u: %u %s", t, trade.ResultRetcode(), trade.ResultRetcodeDescription());
         g_betsCooldown = GetTickCount() + 2000;
        }
     }
  }

//====================================================================
//  P/L HARI INI
//====================================================================
void RecalcToday()
  {
   datetime now = TimeTradeServer();
   if(now == 0)
      return;
   MqlDateTime dt;
   TimeToStruct(now, dt);
   dt.hour = 0;
   dt.min  = 0;
   dt.sec  = 0;
   datetime dayStart = StructToTime(dt);

   double pl     = 0;
   int    trades = 0, losses = 0;
   if(HistorySelect(dayStart, now + 3600))
      for(int i = HistoryDealsTotal() - 1; i >= 0; i--)
        {
         ulong d = HistoryDealGetTicket(i);
         if(d == 0)
            continue;
         long type = HistoryDealGetInteger(d, DEAL_TYPE);
         if(type != DEAL_TYPE_BUY && type != DEAL_TYPE_SELL)
            continue;   // abaikan deposit / withdraw / bonus
         if(!TodayAllSymbols && HistoryDealGetString(d, DEAL_SYMBOL) != _Symbol)
            continue;
         double v = HistoryDealGetDouble(d, DEAL_PROFIT) + HistoryDealGetDouble(d, DEAL_SWAP)
                  + HistoryDealGetDouble(d, DEAL_COMMISSION) + HistoryDealGetDouble(d, DEAL_FEE);
         pl += v;
         long entry = HistoryDealGetInteger(d, DEAL_ENTRY);
         if(entry == DEAL_ENTRY_OUT || entry == DEAL_ENTRY_OUT_BY)
           {
            trades++;
            if(v < 0)
               losses++;
           }
        }

   double base = AccountInfoDouble(ACCOUNT_BALANCE) - pl;   // perkiraan balance awal hari
   g_todayPL     = pl;
   g_todayPct    = (base > 0 ? pl / base * 100.0 : 0);
   g_todayTrades = trades;
   g_todayLosses = losses;
   g_dayStart    = dayStart;
   g_todayDirty  = false;
   g_todayCalcAt = TimeLocal();
  }

//====================================================================
//  REM HARIAN
//====================================================================
bool GuardScope(const string sym)
  {
   return(TodayAllSymbols || sym == _Symbol);
  }

double FloatingScope()
  {
   double f = 0;
   for(int i = PositionsTotal() - 1; i >= 0; i--)
     {
      ulong t = PositionGetTicket(i);
      if(t == 0 || !GuardScope(PositionGetString(POSITION_SYMBOL)))
         continue;
      f += PositionGetDouble(POSITION_PROFIT) + PositionGetDouble(POSITION_SWAP);
     }
   return(f);
  }

// P/L hari ini (tutup + floating) dalam % balance awal hari
double DayPctWithFloating()
  {
   double base = AccountInfoDouble(ACCOUNT_BALANCE) - g_todayPL;
   return(base > 0 ? (g_todayPL + FloatingScope()) / base * 100.0 : 0);
  }

string GVName(const string key)
  {
   return("TPSL_LOCK_" + key + "_" + IntegerToString(AccountInfoInteger(ACCOUNT_LOGIN)));
  }

void SaveLock()
  {
   GlobalVariableSet(GVName("DAY"), (double)g_lockDay);
   GlobalVariableSet(GVName("T"), (double)g_lockTime);
   GlobalVariableSet(GVName("C"), (double)g_lockCode);
   GlobalVariableSet(GVName("V"), 250);   // penanda: kunci disimpan oleh v2.50+
  }

// kunci tetap berlaku walau MT5 / EA di-restart di hari yang sama
void LoadLock()
  {
   if(g_dayStart == 0 || !GlobalVariableCheck(GVName("DAY")))
      return;
   datetime day = (datetime)GlobalVariableGet(GVName("DAY"));
   if(day != g_dayStart)
      return;
   int code = (int)GlobalVariableGet(GVName("C"));
   // kunci rugi dari versi < 2.50 bisa terpicu rugi FLOATING; pakai hanya kalau rugi yang sudah ditutup memang lewat batas
   if(code == 1 && !GlobalVariableCheck(GVName("V")) && !(Guard_MaxLossPct > 0 && g_todayPct <= -Guard_MaxLossPct))
     {
      GlobalVariableDel(GVName("DAY"));
      Print("Rem harian: kunci lama yang terpicu rugi floating dilepas (aturan v2.50).");
      return;
     }
   g_locked   = true;
   g_lockDay  = day;
   g_lockTime = (datetime)GlobalVariableGet(GVName("T"));
   g_lockCode = code;
  }

string LockReason()
  {
   switch(g_lockCode)
     {
      case 1:
         return("batas rugi harian -" + DoubleToString(Guard_MaxLossPct, 1) + "%");
      case 2:
         return("target harian tercapai");
      case 3:
         return("batas " + IntegerToString(Guard_MaxTrades) + " trade/hari");
      case 4:
         return("batas " + IntegerToString(Guard_MaxLosses) + " trade rugi/hari");
     }
   return("rem aktif");
  }

void DeletePendingInScope()
  {
   if(!TradeAllowed())
      return;
   for(int i = OrdersTotal() - 1; i >= 0; i--)
     {
      ulong t = OrderGetTicket(i);
      if(t == 0 || !GuardScope(OrderGetString(ORDER_SYMBOL)))
         continue;
      if(!IsManualOrder(OrderGetInteger(ORDER_REASON)))
         continue;
      ENUM_ORDER_TYPE type = (ENUM_ORDER_TYPE)OrderGetInteger(ORDER_TYPE);
      if(type == ORDER_TYPE_BUY || type == ORDER_TYPE_SELL)
         continue;
      if(trade.OrderDelete(t))
         PrintFormat("Rem harian: pending order #%I64u dihapus.", t);
     }
  }

// tutup posisi manual yang dibuka SETELAH kunci aktif
void EnforceLock()
  {
   if(!TradeAllowed())
      return;
   for(int i = PositionsTotal() - 1; i >= 0; i--)
     {
      ulong t = PositionGetTicket(i);
      if(t == 0 || !GuardScope(PositionGetString(POSITION_SYMBOL)))
         continue;
      if(!IsManual(PositionGetInteger(POSITION_REASON)))
         continue;
      if((datetime)PositionGetInteger(POSITION_TIME) <= g_lockTime)
         continue;   // posisi yang sudah ada sebelum kunci dibiarkan
      if(trade.PositionClose(t))
        {
         string msg = StringFormat("REM HARIAN: posisi baru #%I64u langsung ditutup (%s). Trading dikunci sampai %s.",
                                   t, LockReason(), LocalHHMM(g_lockDay + 86400));
         Print(msg);
         Alert(msg);
        }
     }
   DeletePendingInScope();
  }

void CheckGuard()
  {
   if(!Guard_Enable || g_dayStart == 0)
     {
      g_locked   = false;
      g_warnLoss = false;
      return;
     }
   if(g_locked && g_lockDay != g_dayStart)   // sudah ganti hari -> kunci lepas
     {
      g_locked   = false;
      g_lockCode = 0;
     }

   // yang MENGUNCI hanya hasil trade yang sudah ditutup; rugi floating cukup peringatan (di bawah)
   if(!g_locked)
     {
      int code = 0;
      if(Guard_MaxLossPct > 0 && g_todayPct <= -Guard_MaxLossPct)
         code = 1;
      else if(Guard_StopAtTarget && DailyTargetPct > 0 && g_todayPct >= DailyTargetPct)
         code = 2;
      else if(Guard_MaxTrades > 0 && g_todayTrades >= Guard_MaxTrades)
         code = 3;
      else if(Guard_MaxLosses > 0 && g_todayLosses >= Guard_MaxLosses)
         code = 4;
      if(code != 0)
        {
         g_locked   = true;
         g_lockCode = code;
         g_lockTime = TimeTradeServer();
         g_lockDay  = g_dayStart;
         SaveLock();
         string msg = "REM HARIAN AKTIF: " + LockReason() + ". Entry baru " +
                      (Guard_Block ? "dikunci" : "sebaiknya dihentikan") + " sampai " + LocalHHMM(g_lockDay + 86400) + ".";
         Print(msg);
         Alert(msg);
        }
     }

   // peringatan: rugi tutup + floating lewat batas selagi posisi masih terbuka -> TIDAK mengunci apa pun
   bool   warn   = false;
   double dayPct = 0;
   if(!g_locked && Guard_MaxLossPct > 0)
     {
      dayPct = DayPctWithFloating();
      // jeda 10%: peringatan baru lepas kalau rugi jelas membaik, supaya tidak bunyi berulang di sekitar batas
      warn = (dayPct <= -Guard_MaxLossPct) || (g_warnLoss && dayPct <= -Guard_MaxLossPct * 0.9);
     }
   if(warn && !g_warnLoss)
     {
      string msg = "PERINGATAN rugi harian " + Signed(dayPct, 2) + "% (batas -" + DoubleToString(Guard_MaxLossPct, 1) +
                   "%). Posisi masih terbuka, entry TIDAK dikunci. Kunci aktif kalau rugi yang sudah ditutup mencapai batas.";
      Print(msg);
      Alert(msg);
     }
   g_warnLoss = warn;

   if(g_locked && Guard_Block)
      EnforceLock();   // hanya menutup posisi BARU setelah kunci; posisi lama & CLOSE ALL tidak diganggu
  }

//====================================================================
//  INFO PASAR: CANDLE & BERITA
//====================================================================
string TfName(const ENUM_TIMEFRAMES tf)
  {
   return(StringSubstr(EnumToString(tf), 7));   // "PERIOD_M5" -> "M5"
  }

string CandleText()
  {
   ENUM_TIMEFRAMES list[3];
   list[0] = (ENUM_TIMEFRAMES)_Period;
   list[1] = PERIOD_M5;
   list[2] = PERIOD_M15;
   long   now = (long)TimeTradeServer();
   string out = "";
   for(int i = 0; i < 3; i++)
     {
      bool dup = false;
      for(int k = 0; k < i; k++)
         if(list[k] == list[i])
            dup = true;
      if(dup)
         continue;
      int ps = PeriodSeconds(list[i]);
      if(ps <= 0 || ps > 86400)
         continue;
      long rem = ps - (now % ps);
      out += (out == "" ? "" : "  ") + TfName(list[i]) + " " + MMSS(rem);
     }
   return(out);
  }

void RefreshNews()
  {
   g_newsFetchedAt = TimeLocal();
   g_newsTime = 0;
   g_newsName = "";
   g_newsMore = 0;
   g_newsOk   = false;
   datetime now = TimeTradeServer();
   if(now == 0)
      return;

   MqlCalendarValue vals[];
   if(!CalendarValueHistory(vals, now - 900, now + 3 * 86400, NULL, News_Currency))
      return;
   g_newsOk = true;

   for(int i = 0; i < ArraySize(vals); i++)
     {
      if(vals[i].time < now - 300)
         continue;   // sudah lewat lebih dari 5 menit
      MqlCalendarEvent ev;
      if(!CalendarEventById(vals[i].event_id, ev))
         continue;
      if(ev.importance != CALENDAR_IMPORTANCE_HIGH)
         continue;
      if(g_newsTime == 0 || vals[i].time < g_newsTime)
        {
         g_newsTime = vals[i].time;
         g_newsName = ev.name;
         g_newsMore = 0;
        }
      else if(vals[i].time == g_newsTime)
         g_newsMore++;
     }
  }

string NewsText(color &clr)
  {
   clr = clrSilver;
   if(!g_newsOk)
      return("Berita: kalender belum tersedia");
   if(g_newsTime == 0)
      return("Berita " + News_Currency + ": tidak ada yg berdampak tinggi 3 hari ke depan");

   string name = g_newsName;
   if(StringLen(name) > 26)
      name = StringSubstr(name, 0, 25) + "..";
   if(g_newsMore > 0)
      name += " +" + IntegerToString(g_newsMore);

   long secs = (long)(g_newsTime - TimeTradeServer());
   if(secs > 0)
     {
      if(secs <= 300)
         clr = PL_ColorDn;
      else if(secs <= 1800)
         clr = clrOrange;
      return("Berita " + name + " " + LocalHHMM(g_newsTime) + " (" + Dur(secs) + " lagi)");
     }
   clr = PL_ColorDn;
   return("BERITA RILIS: " + name + " (" + Dur(secs) + " lalu)");
  }

void CheckNewsAlert()
  {
   if(!ShowNews || News_AlertMin <= 0 || g_newsTime == 0 || g_newsAlerted == g_newsTime)
      return;
   long secs = (long)(g_newsTime - TimeTradeServer());
   if(secs > 0 && secs <= (long)News_AlertMin * 60)
     {
      g_newsAlerted = g_newsTime;
      PlaySound(News_Sound);
      PrintFormat("Berita %s dalam %s (%s).", g_newsName, Dur(secs), LocalHHMM(g_newsTime));
     }
  }

//====================================================================
//  SESI PASAR (otomatis ikut DST Eropa & Amerika)
//====================================================================
datetime MkUTC(const int y, const int mon, const int d, const int h)
  {
   MqlDateTime t;
   t.year = y;
   t.mon  = mon;
   t.day  = d;
   t.hour = h;
   t.min  = 0;
   t.sec  = 0;
   t.day_of_week = 0;
   t.day_of_year = 0;
   return(StructToTime(t));
  }

int Dow(const int y, const int mon, const int d)
  {
   MqlDateTime t;
   TimeToStruct(MkUTC(y, mon, d, 0), t);
   return(t.day_of_week);   // 0 = Minggu
  }

int NthSunday(const int y, const int mon, const int n)
  {
   int first = 1 + (7 - Dow(y, mon, 1)) % 7;
   return(first + 7 * (n - 1));
  }

int LastSunday31(const int y, const int mon)   // bulan 31 hari (Maret, Oktober)
  {
   return(31 - Dow(y, mon, 31));
  }

bool UsDst(const datetime utc)   // minggu ke-2 Maret s/d minggu ke-1 November
  {
   MqlDateTime t;
   TimeToStruct(utc, t);
   datetime a = MkUTC(t.year, 3, NthSunday(t.year, 3, 2), 7);
   datetime b = MkUTC(t.year, 11, NthSunday(t.year, 11, 1), 6);
   return(utc >= a && utc < b);
  }

bool EuDst(const datetime utc)   // minggu terakhir Maret s/d minggu terakhir Oktober
  {
   MqlDateTime t;
   TimeToStruct(utc, t);
   datetime a = MkUTC(t.year, 3, LastSunday31(t.year, 3), 1);
   datetime b = MkUTC(t.year, 10, LastSunday31(t.year, 10), 1);
   return(utc >= a && utc < b);
  }

// jam buka (UTC) sesi s pada hari UTC day0; tiap sesi 9 jam
datetime SessionOpen(const int s, const datetime day0)
  {
   datetime noon = day0 + 12 * 3600;
   if(s == 0)
      return(day0);                                       // Tokyo 09:00 JST   = 00:00 UTC
   if(s == 1)
      return(day0 + (EuDst(noon) ? 7 : 8) * 3600);        // London 08:00 waktu London
   return(day0 + (UsDst(noon) ? 12 : 13) * 3600);         // New York 08:00 waktu New York
  }

long LocalOffsetUTC()
  {
   return((long)MathRound((double)(TimeLocal() - TimeGMT()) / 60.0) * 60);
  }

// dua baris: sesi aktif (txt) dan sesi berikutnya (nxt); label MT5 maksimal 63 karakter
void SessionLines(string &txt, color &clr, string &nxt, color &nclr)
  {
   clr  = clrSilver;
   nclr = clrSilver;
   nxt  = "";
   datetime now = TimeGMT();
   MqlDateTime t;
   TimeToStruct(now, t);
   datetime today0 = MkUTC(t.year, t.mon, t.day, 0);

   string   active    = "";
   int      nActive   = 0;
   datetime nextOpen  = 0;
   int      nextS     = -1;
   datetime firstClose = 0;     // sesi aktif yang paling cepat tutup
   int      closeS     = -1;
   for(int d = -1; d <= 4; d++)
     {
      datetime    day0 = today0 + d * 86400;
      MqlDateTime dd;
      TimeToStruct(day0, dd);
      if(dd.day_of_week == 0 || dd.day_of_week == 6)
         continue;   // Sabtu/Minggu tidak ada sesi
      for(int s = 0; s < 3; s++)
        {
         datetime op = SessionOpen(s, day0);
         datetime cl = op + 9 * 3600;
         if(now >= op && now < cl)
           {
            if(StringFind(active, g_sesName[s]) < 0)
              {
               active += (active == "" ? "" : "+") + g_sesName[s];
               nActive++;
              }
            if(firstClose == 0 || cl < firstClose)
              {
               firstClose = cl;
               closeS     = s;
              }
           }
         else if(op > now && (nextOpen == 0 || op < nextOpen))
           {
            nextOpen = op;
            nextS    = s;
           }
        }
     }

   // akhir pekan: Jumat setelah NY tutup s/d Minggu malam (UTC)
   bool weekend = (t.day_of_week == 6) || (t.day_of_week == 0 && t.hour < 22) ||
                  (t.day_of_week == 5 && now >= SessionOpen(2, today0) + 9 * 3600);
   txt = (active == "") ? (weekend ? "Pasar tutup (weekend)" : "Sesi sepi") : "Sesi " + active;
   if(closeS >= 0)   // berapa lama lagi sesi aktif tutup
     {
      string left = Dur((long)(firstClose - now));
      txt += (nActive > 1) ? " (" + g_sesName[closeS] + " tutup " + left + " lagi)" : " (sisa " + left + ")";
     }
   if(nextS >= 0)
     {
      long        off  = LocalOffsetUTC();
      long        secs = (long)(nextOpen - now);
      MqlDateTime a, b;
      TimeToStruct((datetime)(now + off), a);
      TimeToStruct((datetime)(nextOpen + off), b);
      string when = TimeToString((datetime)(nextOpen + off), TIME_MINUTES);
      if(a.day != b.day)
         when = g_dayName[b.day_of_week] + " " + when;
      nxt = "Berikutnya " + g_sesName[nextS] + " " + when + " (" + Dur(secs) + " lagi)";
      if(secs <= 900)
         nclr = clrOrange;   // sesi baru buka <= 15 menit lagi
     }
  }

//====================================================================
//  LABEL DI CHART
//====================================================================
int LineHeight()
  {
   int dpi = TerminalInfoInteger(TERMINAL_SCREEN_DPI);
   if(dpi <= 0)
      dpi = 96;
   return((int)MathRound(PL_FontSize * dpi / 72.0 * 1.5));
  }

void SetLabel(const string name, const int corner, const int anchor,
              const int x, const int y, const string text, const color clr)
  {
   if(ObjectFind(0, name) < 0)
     {
      ObjectCreate(0, name, OBJ_LABEL, 0, 0, 0);
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
      ObjectSetInteger(0, name, OBJPROP_BACK, false);
      ObjectSetString(0, name, OBJPROP_FONT, "Consolas");
      ObjectSetInteger(0, name, OBJPROP_FONTSIZE, PL_FontSize);
     }
   ObjectSetInteger(0, name, OBJPROP_CORNER, corner);
   ObjectSetInteger(0, name, OBJPROP_ANCHOR, anchor);
   ObjectSetInteger(0, name, OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0, name, OBJPROP_YDISTANCE, y);
   ObjectSetString(0, name, OBJPROP_TEXT, text);
   ObjectSetInteger(0, name, OBJPROP_COLOR, clr);
   ObjectSetInteger(0, name, OBJPROP_TIMEFRAMES, OBJ_ALL_PERIODS);
  }

// baris ringkasan di pojok kanan atas
void PanelLine(const string key, const int row, const string text, const color clr)
  {
   int lh = LineHeight();
   SetLabel(PFX + key, CORNER_RIGHT_UPPER, ANCHOR_RIGHT_UPPER, 10, lh + 4 + row * lh, text, clr);
  }

//====================================================================
//  KARTU INFO (pojok kiri bawah, baris tombol di atasnya)
//====================================================================
#define PFX_CARD "TPSLPL_card_"

string   g_cKey[];
string   g_cVal[];
color    g_cClr[];
int      g_cKind[];           // 0 = nama | nilai, 1 = judul seksi, 2 = spanduk (satu kolom)
int      g_cardDrawn    = 0;  // jumlah baris yang objeknya sudah dibuat
int      g_cardW        = 0;  // lebar kartu (piksel)
datetime g_cardShrinkAt = 0;  // kartu baru boleh menyempit lagi setelah jam ini (supaya tidak goyang)

// zona yang tidak boleh ditimpa label garis (piksel dari atas chart; right = jarak tepi kiri chart ke sisi kanan zona)
int      g_cardTop = 0, g_cardBot = 0, g_cardRight = 0;   // kartu info (kiri bawah)
int      g_btnTop  = 0, g_btnBot  = 0, g_btnRight  = 0;   // baris tombol di atas kartu
int      g_histTop = 0, g_histBot = 0, g_histRight = 0;   // panel history (kanan kartu)
int      g_btnSlotRight = 0;   // sisi kanan semua slot tombol yang diaktifkan, tampil atau tidak (stabil)
#define  PANEL_MARGIN 10                                  // jarak kartu & tombol ke tepi kiri / bawah chart

int ScreenDpi()
  {
   int dpi = TerminalInfoInteger(TERMINAL_SCREEN_DPI);
   return(dpi > 0 ? dpi : 96);
  }

// jumlah uang tanpa tanda +, dengan pemisah ribuan: $2,880.07
string Amount(const double v)
  {
   string s   = DoubleToString(MathAbs(v), 2);
   int    dot = StringFind(s, ".");
   string ip  = (dot >= 0) ? StringSubstr(s, 0, dot) : s;
   string fp  = (dot >= 0) ? StringSubstr(s, dot) : "";
   string out = "";
   int    len = StringLen(ip);
   for(int i = 0; i < len; i++)
     {
      if(i > 0 && (len - i) % 3 == 0)
         out += ",";
      out += StringSubstr(ip, i, 1);
     }
   string sign = (NormalizeDouble(v, 2) < 0) ? "-" : "";
   string ccy  = AccountInfoString(ACCOUNT_CURRENCY);
   if(ccy == "USD")
      return(sign + "$" + out + fp);
   return(sign + out + fp + " " + ccy);
  }

// dolar akun -> rupiah bulat dengan pemisah ribuan titik: +Rp553.000
string Rupiah(const double usd)
  {
   double v   = MathRound(usd * IDR_Rate);
   string ip  = DoubleToString(MathAbs(v), 0);
   string out = "";
   int    len = StringLen(ip);
   for(int i = 0; i < len; i++)
     {
      if(i > 0 && (len - i) % 3 == 0)
         out += ".";
      out += StringSubstr(ip, i, 1);
     }
   return((v > 0 ? "+" : (v < 0 ? "-" : "")) + "Rp" + out);
  }

string AfterPrefix(const string s, const string prefix)
  {
   if(StringFind(s, prefix) == 0)
      return(StringSubstr(s, StringLen(prefix)));
   return(s);
  }

// warna abu-abu bawaan diganti warna nilai netral kartu
color Neutral(const color c)
  {
   return(c == clrSilver ? Card_TextColor : c);
  }

// lebar teks dalam piksel dengan font panel (ambil yang terbesar: ukuran asli vs taksiran Consolas)
int TextW(const string s)
  {
   if(s == "")
      return(0);
   uint w = 0, h = 0;
   TextSetFont("Consolas", -PL_FontSize * 10);
   TextGetSize(s, w, h);
   int est = (int)MathCeil(StringLen(s) * 0.56 * PL_FontSize * ScreenDpi() / 72.0);
   return(MathMax((int)w, est));
  }

void CardReset()
  {
   ArrayResize(g_cKey, 0);
   ArrayResize(g_cVal, 0);
   ArrayResize(g_cClr, 0);
   ArrayResize(g_cKind, 0);
  }

void CardAdd(const int kind, const string key, const string val, const color clr)
  {
   int k = ArraySize(g_cKind);
   ArrayResize(g_cKey, k + 1);
   ArrayResize(g_cVal, k + 1);
   ArrayResize(g_cClr, k + 1);
   ArrayResize(g_cKind, k + 1);
   g_cKey[k]  = key;
   g_cVal[k]  = val;
   g_cClr[k]  = clr;
   g_cKind[k] = kind;
  }

void CardRow(const string key, const string val, const color clr)
  {
   CardAdd(0, key, val, clr);
  }

void CardHeader(const string title)
  {
   CardAdd(1, title, "", Card_HeaderColor);
  }

// judul seksi + teks kecil rata kanan di barisnya (mis. "2 trade | target 3%")
void CardHeaderR(const string title, const string right, const color rclr)
  {
   CardAdd(1, title, right, rclr);
  }

// tambah spasi di kiri sampai panjang w karakter (font kartu Consolas -> kolom angka jadi lurus)
string PadLeft(const string str, const int w)
  {
   string out = str;
   while(StringLen(out) < w)
      out = " " + out;
   return(out);
  }

void CardBanner(const string text, const color clr)
  {
   CardAdd(2, text, "", clr);
  }

// kotak (latar kartu / garis pemisah) di pojok kiri bawah:
// x = jarak tepi kiri chart ke sisi kiri kotak, y = jarak tepi BAWAH chart ke sisi ATAS kotak
void CardRect(const string name, const int x, const int y, const int w, const int h,
              const color bg, const color border)
  {
   if(ObjectFind(0, name) < 0)
     {
      ObjectCreate(0, name, OBJ_RECTANGLE_LABEL, 0, 0, 0);
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
      ObjectSetInteger(0, name, OBJPROP_BACK, false);
      ObjectSetInteger(0, name, OBJPROP_BORDER_TYPE, BORDER_FLAT);
      ObjectSetInteger(0, name, OBJPROP_WIDTH, 1);
     }
   ObjectSetInteger(0, name, OBJPROP_CORNER, CORNER_LEFT_LOWER);
   ObjectSetInteger(0, name, OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0, name, OBJPROP_YDISTANCE, y);
   ObjectSetInteger(0, name, OBJPROP_XSIZE, w);
   ObjectSetInteger(0, name, OBJPROP_YSIZE, h);
   ObjectSetInteger(0, name, OBJPROP_BGCOLOR, bg);
   ObjectSetInteger(0, name, OBJPROP_COLOR, border);
   ObjectSetInteger(0, name, OBJPROP_TIMEFRAMES, OBJ_ALL_PERIODS);
  }

void CardDeleteFrom(const int from)
  {
   for(int i = from; i < g_cardDrawn; i++)
     {
      ObjectDelete(0, PFX_CARD + "k" + IntegerToString(i));
      ObjectDelete(0, PFX_CARD + "v" + IntegerToString(i));
      ObjectDelete(0, PFX_CARD + "d" + IntegerToString(i));
     }
  }

// gambar kartu di pojok kiri bawah dari baris yang sudah dikumpulkan;
// hasil = jarak tepi bawah chart ke sisi atas kartu (baris tombol ditaruh di atasnya)
int CardDraw()
  {
   int    n   = ArraySize(g_cKind);
   int    lh  = LineHeight();
   double sc  = ScreenDpi() / 96.0;
   int    pad = (int)MathRound(10 * sc);   // jarak teks ke tepi kartu
   int    gap = (int)MathRound(18 * sc);   // jarak minimal kolom nama ke kolom nilai
   int    mar = PANEL_MARGIN;              // jarak kartu ke tepi kiri & bawah chart
   int    sep = MathMax(lh / 3, 3);        // ruang di atas & bawah garis pemisah
   int    chH = (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS, 0);
   string bg  = PFX_CARD + "bg";

   if(n == 0)
     {
      CardDeleteFrom(0);
      g_cardDrawn = 0;
      ObjectDelete(0, bg);
      g_cardTop = 0;
      g_cardBot = 0;
      return(mar);
     }

   // lebar: kolom nama + kolom nilai, atau spanduk/judul yang paling panjang
   int keyW = 0, valW = 0, fullW = 0;
   for(int i = 0; i < n; i++)
     {
      if(g_cKind[i] == 0)
        {
         keyW = MathMax(keyW, TextW(g_cKey[i]));
         valW = MathMax(valW, TextW(g_cVal[i]));
        }
      else if(g_cKind[i] == 1 && g_cVal[i] != "")
         fullW = MathMax(fullW, TextW(g_cKey[i]) + gap + TextW(g_cVal[i]));
      else
         fullW = MathMax(fullW, TextW(g_cKey[i]));
     }
   int w = MathMax(keyW + gap + valW, fullW) + 2 * pad;
   if(w > g_cardW || TimeLocal() >= g_cardShrinkAt)
     {
      if(w != g_cardW)
         g_cardShrinkAt = TimeLocal() + 30;
      g_cardW = w;
     }
   w = g_cardW;

   // tinggi
   int h = pad + pad / 2;
   for(int i = 0; i < n; i++)
     {
      h += lh;
      if(g_cKind[i] == 1 && i > 0)
         h += 2 * sep;
     }

   // latar dibuat lebih dulu supaya teks tergambar di atasnya
   if(ObjectFind(0, bg) < 0)
      CardDeleteFrom(0);
   int top = mar + h;                      // jarak tepi bawah chart ke sisi atas kartu
   CardRect(bg, mar, top, w, h, Card_BgColor, Card_BorderColor);

   // catat zona kartu (piksel dari atas chart) supaya label garis harga tidak menimpanya
   g_cardTop   = chH - top;
   g_cardBot   = chH - mar;
   g_cardRight = mar + w;

   // y = jarak sisi atas kartu ke sisi atas baris; posisi objek = top - y dari tepi bawah chart
   int y = pad;
   for(int i = 0; i < n; i++)
     {
      string kn = PFX_CARD + "k" + IntegerToString(i);
      string vn = PFX_CARD + "v" + IntegerToString(i);
      string dn = PFX_CARD + "d" + IntegerToString(i);
      if(g_cKind[i] == 1 && i > 0)
        {
         y += sep;
         CardRect(dn, mar + pad, top - (y - sep / 2), w - 2 * pad, 1, Card_BorderColor, Card_BorderColor);
         y += sep;
        }
      else
         ObjectDelete(0, dn);

      if(g_cKind[i] == 0)
        {
         SetLabel(kn, CORNER_LEFT_LOWER, ANCHOR_LEFT_UPPER, mar + pad, top - y, g_cKey[i], Card_KeyColor);
         SetLabel(vn, CORNER_LEFT_LOWER, ANCHOR_RIGHT_UPPER, mar + w - pad, top - y, g_cVal[i], g_cClr[i]);
        }
      else
        {
         // judul seksi: nama selalu warna judul, teks kanan (kalau ada) warna g_cClr; spanduk: warna g_cClr
         SetLabel(kn, CORNER_LEFT_LOWER, ANCHOR_LEFT_UPPER, mar + pad, top - y, g_cKey[i],
                  g_cKind[i] == 1 ? Card_HeaderColor : g_cClr[i]);
         if(g_cKind[i] == 1 && g_cVal[i] != "")
            SetLabel(vn, CORNER_LEFT_LOWER, ANCHOR_RIGHT_UPPER, mar + w - pad, top - y, g_cVal[i], g_cClr[i]);
         else
            ObjectDelete(0, vn);
        }
      y += lh;
     }
   CardDeleteFrom(n);
   g_cardDrawn = n;
   return(top);
  }

//====================================================================
//  PANEL HISTORY (tombol HISTORY ON/OFF; terpisah dari kartu info)
//  Trade yang sudah ditutup hari ini (jam server sejak g_dayStart), terbaru
//  di atas, maksimal History_Rows baris, ditaruh di kanan kartu info dengan
//  sisi bawah sejajar kartu. Data di-cache: dihitung ulang hanya saat ada
//  deal baru, ganti hari, atau tiap 10 detik (OnTimer), BUKAN tiap tick.
//  Objek hanya digambar ulang kalau data / posisi panel berubah.
//  Status ON/OFF disimpan di Global Variable seperti TRAIL.
//====================================================================
string   g_hTime[];            // jam tutup (jam PC)
string   g_hSym[];             // simbol
string   g_hSide[];            // arah posisi: BUY / SELL
string   g_hLot[];             // lot yang ditutup
string   g_hPrice[];           // "entry -> exit"
double   g_hPL[];              // P/L bersih: profit + swap + komisi + fee (komisi masuk dibagi sebanding lot)
string   g_hWhy[];             // penyebab tutup: TP / SL / SO / manual / EA
color    g_hWhyClr[];
int      g_hCount  = 0;        // jumlah trade tutup hari ini (semua, bukan hanya yang tampil)
int      g_hWin    = 0;        // trade untung
int      g_hLoss   = 0;        // trade rugi
double   g_hTotal  = 0;        // total P/L semua trade tutup hari ini
string   g_hUsed[];            // nama objek panel yang dipakai gambar terakhir
string   g_histKey = "";       // tanda gambar terakhir; sama -> objek tidak disentuh
int      g_histW   = 0;        // ukuran panel terakhir (piksel)
int      g_histH   = 0;

string HistGV()
  {
   return("TPSL_HIST_" + _Symbol + "_" + IntegerToString(AccountInfoInteger(ACCOUNT_LOGIN)));
  }

// status awal: dari Global Variable (bertahan saat update EA / ganti timeframe / MT5 restart),
// kembali ke History_Default kalau input EA diubah atau EA dilepas lalu dipasang lagi
void HistInit()
  {
   g_histOn = History_Default;
   if(UninitializeReason() != REASON_PARAMETERS && GlobalVariableCheck(HistGV()))
      g_histOn = (GlobalVariableGet(HistGV()) != 0.0);
   GlobalVariableSet(HistGV(), g_histOn ? 1.0 : 0.0);
   g_histDirty = true;
  }

void HistToggle()
  {
   g_histOn = !g_histOn;
   GlobalVariableSet(HistGV(), g_histOn ? 1.0 : 0.0);
   if(g_histOn)
     {
      RecalcHistory();   // langsung diisi, tidak menunggu timer
      Print("Panel history ON (tombol HISTORY).");
     }
   else
      Print("Panel history OFF (tombol HISTORY).");
  }

int HistRowsMax()
  {
   return(MathMax(1, MathMin(History_Rows, 50)));
  }

// jumlah desimal harga sebuah simbol (2 kalau simbol tidak dikenal)
int SymDigits(const string sym)
  {
   long d = 0;
   if(!SymbolInfoInteger(sym, SYMBOL_DIGITS, d))
      return(2);
   return((int)d);
  }

// penyebab penutupan dari DEAL_REASON deal keluar
string HistReason(const long r, color &clr)
  {
   clr = Card_KeyColor;
   if(r == DEAL_REASON_TP)
      return("TP");
   if(r == DEAL_REASON_SL)
      return("SL");
   if(r == DEAL_REASON_SO)
     {
      clr = PL_ColorDn;
      return("SO");
     }
   if(r == DEAL_REASON_CLIENT || r == DEAL_REASON_MOBILE || r == DEAL_REASON_WEB)
      return("manual");
   if(r == DEAL_REASON_EXPERT)
      return("EA");   // termasuk CLOSE ALL / PARTIAL dari EA ini
   return("lain");
  }

int HistFind(const long &ids[], const long id)
  {
   for(int i = 0; i < ArraySize(ids); i++)
      if(ids[i] == id)
         return(i);
   return(-1);
  }

// kumpulkan deal masuk per posisi: total lot, lot x harga (untuk harga rata-rata), komisi + fee
void HistAddIn(long &ids[], double &vol[], double &pv[], double &cost[],
               const long id, const double v, const double price, const double c)
  {
   int k = HistFind(ids, id);
   if(k < 0)
     {
      k = ArraySize(ids);
      ArrayResize(ids, k + 1);
      ArrayResize(vol, k + 1);
      ArrayResize(pv, k + 1);
      ArrayResize(cost, k + 1);
      ids[k]  = id;
      vol[k]  = 0;
      pv[k]   = 0;
      cost[k] = 0;
     }
   vol[k]  += v;
   pv[k]   += v * price;
   cost[k] += c;
  }

// hitung ulang data panel history (dipanggil OnTimer / tombol, bukan tiap tick).
// Satu HistorySelect hari ini: deal keluar (OUT / OUT_BY) = baris, harga entry dari deal
// IN dengan DEAL_POSITION_ID yang sama di seleksi yang sama. HistorySelectByPosition hanya
// untuk posisi yang dibuka SEBELUM hari ini (deal IN-nya di luar seleksi), sekali per posisi.
void RecalcHistory()
  {
   datetime now = TimeTradeServer();
   if(g_dayStart == 0 || now == 0)
      return;   // awal hari belum diketahui -> dicoba lagi di timer berikutnya
   if(!HistorySelect(g_dayStart, now + 3600))
      return;

   long     inId[];
   double   inVol[], inPV[], inCost[];
   int      total = HistoryDealsTotal();
   long     oPos[], oMsc[], oWhy[];
   datetime oTime[];
   string   oSym[];
   bool     oBuy[];
   double   oVol[], oPrice[], oPL[];
   ArrayResize(oPos, total);
   ArrayResize(oMsc, total);
   ArrayResize(oWhy, total);
   ArrayResize(oTime, total);
   ArrayResize(oSym, total);
   ArrayResize(oBuy, total);
   ArrayResize(oVol, total);
   ArrayResize(oPrice, total);
   ArrayResize(oPL, total);
   int n = 0;

//--- 1. deal hari ini: IN dikumpulkan per posisi, OUT / OUT_BY dalam cakupan = trade tutup
   for(int i = total - 1; i >= 0; i--)
     {
      ulong d = HistoryDealGetTicket(i);
      if(d == 0)
         continue;
      long type = HistoryDealGetInteger(d, DEAL_TYPE);
      if(type != DEAL_TYPE_BUY && type != DEAL_TYPE_SELL)
         continue;   // abaikan deposit / withdraw / bonus
      long   entry = HistoryDealGetInteger(d, DEAL_ENTRY);
      long   pos   = HistoryDealGetInteger(d, DEAL_POSITION_ID);
      double vol   = HistoryDealGetDouble(d, DEAL_VOLUME);
      double cost  = HistoryDealGetDouble(d, DEAL_COMMISSION) + HistoryDealGetDouble(d, DEAL_FEE);
      if(entry == DEAL_ENTRY_IN)
        {
         HistAddIn(inId, inVol, inPV, inCost, pos, vol, HistoryDealGetDouble(d, DEAL_PRICE), cost);
         continue;
        }
      if(entry != DEAL_ENTRY_OUT && entry != DEAL_ENTRY_OUT_BY)
         continue;
      string sym = HistoryDealGetString(d, DEAL_SYMBOL);
      if(!TodayAllSymbols && sym != _Symbol)
         continue;
      oPos[n]   = pos;
      oMsc[n]   = HistoryDealGetInteger(d, DEAL_TIME_MSC);
      oWhy[n]   = HistoryDealGetInteger(d, DEAL_REASON);
      oTime[n]  = (datetime)HistoryDealGetInteger(d, DEAL_TIME);
      oSym[n]   = sym;
      oBuy[n]   = (type == DEAL_TYPE_SELL);   // deal keluar berlawanan arah dengan posisinya
      oVol[n]   = vol;
      oPrice[n] = HistoryDealGetDouble(d, DEAL_PRICE);
      oPL[n]    = HistoryDealGetDouble(d, DEAL_PROFIT) + HistoryDealGetDouble(d, DEAL_SWAP) + cost;
      n++;
     }

//--- 2. urutkan terbaru dulu (deal sudah dibaca dari belakang, jadi biasanya sudah urut)
   int ord[];
   ArrayResize(ord, n);
   for(int i = 0; i < n; i++)
     {
      int j = i;
      while(j > 0 && oMsc[ord[j - 1]] < oMsc[i])
        {
         ord[j] = ord[j - 1];
         j--;
        }
      ord[j] = i;
     }

//--- 3. posisi yang dibuka sebelum hari ini: deal IN dicari per posisi (seleksi history berganti)
   for(int i = 0; i < n; i++)
     {
      if(HistFind(inId, oPos[i]) >= 0)
         continue;
      HistAddIn(inId, inVol, inPV, inCost, oPos[i], 0, 0, 0);   // ditandai sudah dicari
      if(!HistorySelectByPosition(oPos[i]))
         continue;
      for(int k = HistoryDealsTotal() - 1; k >= 0; k--)
        {
         ulong d = HistoryDealGetTicket(k);
         if(d == 0 || HistoryDealGetInteger(d, DEAL_ENTRY) != DEAL_ENTRY_IN)
            continue;
         HistAddIn(inId, inVol, inPV, inCost, oPos[i], HistoryDealGetDouble(d, DEAL_VOLUME),
                   HistoryDealGetDouble(d, DEAL_PRICE),
                   HistoryDealGetDouble(d, DEAL_COMMISSION) + HistoryDealGetDouble(d, DEAL_FEE));
        }
     }

//--- 4. isi cache: semua trade untuk total & winrate, hanya History_Rows terbaru untuk baris
   int show = MathMin(n, HistRowsMax());
   ArrayResize(g_hTime, show);
   ArrayResize(g_hSym, show);
   ArrayResize(g_hSide, show);
   ArrayResize(g_hLot, show);
   ArrayResize(g_hPrice, show);
   ArrayResize(g_hPL, show);
   ArrayResize(g_hWhy, show);
   ArrayResize(g_hWhyClr, show);
   g_hCount = n;
   g_hWin   = 0;
   g_hLoss  = 0;
   g_hTotal = 0;
   for(int r = 0; r < n; r++)
     {
      int    i  = ord[r];
      int    k  = HistFind(inId, oPos[i]);
      double pl = oPL[i];
      double ep = 0;   // harga entry (0 = tidak diketahui)
      if(k >= 0 && inVol[k] > 0)
        {
         pl += inCost[k] * MathMin(oVol[i] / inVol[k], 1.0);   // komisi masuk, sebanding lot yang ditutup
         ep  = inPV[k] / inVol[k];
        }
      g_hTotal += pl;
      double rp = NormalizeDouble(pl, 2);
      if(rp > 0)
         g_hWin++;
      else if(rp < 0)
         g_hLoss++;
      if(r >= show)
         continue;

      int   dg  = SymDigits(oSym[i]);
      color clr = Card_KeyColor;
      g_hTime[r]   = LocalHHMM(oTime[i]);
      g_hSym[r]    = oSym[i];
      g_hSide[r]   = oBuy[i] ? "BUY" : "SELL";
      g_hLot[r]    = DoubleToString(oVol[i], 2);
      g_hPrice[r]  = (ep > 0 ? DoubleToString(ep, dg) : "?") + " -> " + DoubleToString(oPrice[i], dg);
      g_hPL[r]     = pl;
      g_hWhy[r]    = HistReason(oWhy[i], clr);
      g_hWhyClr[r] = clr;
     }

   g_histDirty  = false;
   g_histCalcAt = TimeLocal();
   g_histDay    = g_dayStart;
   g_histVer++;
  }

// isi & warna satu sel tabel: 0 jam, 1 simbol, 2 arah, 3 lot, 4 entry -> exit, 5 P/L, 6 penyebab
string HistCell(const int i, const int j)
  {
   switch(j)
     {
      case 0:
         return(g_hTime[i]);
      case 1:
         return(g_hSym[i]);
      case 2:
         return(g_hSide[i]);
      case 3:
         return(g_hLot[i]);
      case 4:
         return(g_hPrice[i]);
      case 5:
         return(Money(g_hPL[i]));
      default:
         break;
     }
   return(g_hWhy[i]);
  }

color HistCellColor(const int i, const int j)
  {
   if(j == 0)
      return(Card_KeyColor);
   if(j == 5)
      return(Neutral(PLColor(g_hPL[i])));
   if(j == 6)
      return(g_hWhyClr[i]);
   return(Card_TextColor);
  }

void HistUse(const string name)
  {
   int k = ArraySize(g_hUsed);
   ArrayResize(g_hUsed, k + 1);
   g_hUsed[k] = name;
  }

// label panel history di pojok kiri bawah (y = jarak tepi BAWAH chart ke sisi atas teks)
void HistText(const string key, const int anchor, const int x, const int y, const string text, const color clr)
  {
   SetLabel(PFX_HIST + key, CORNER_LEFT_LOWER, anchor, x, y, text, clr);
   HistUse(PFX_HIST + key);
  }

void HistRect(const string key, const int x, const int y, const int w, const int h, const color bg, const color border)
  {
   CardRect(PFX_HIST + key, x, y, w, h, bg, border);
   HistUse(PFX_HIST + key);
  }

// hapus objek panel yang tidak dipakai gambar terakhir (baris berkurang, kolom simbol hilang, dst.)
void HistSweep()
  {
   for(int i = ObjectsTotal(0, 0, -1) - 1; i >= 0; i--)
     {
      string name = ObjectName(0, i, 0, -1);
      if(StringFind(name, PFX_HIST) != 0)
         continue;
      bool used = false;
      for(int k = 0; k < ArraySize(g_hUsed); k++)
         if(g_hUsed[k] == name)
           {
            used = true;
            break;
           }
      if(!used)
         ObjectDelete(0, name);
     }
  }

// gambar panel dari cache. x0 = jarak tepi kiri chart ke sisi kiri panel, nRow = baris trade yang muat
void HistRender(const int x0, const int nRow)
  {
   int    lh  = LineHeight();
   double sc  = ScreenDpi() / 96.0;
   int    pad = (int)MathRound(10 * sc);   // jarak teks ke tepi panel
   int    cg  = (int)MathRound(14 * sc);   // jarak antar kolom
   int    sep = MathMax(lh / 3, 3);        // ruang di atas & bawah garis pemisah
   int    mar = PANEL_MARGIN;
   bool   empty = (g_hCount == 0);

   // latar dibuat lebih dulu supaya teks tergambar di atasnya
   if(ObjectFind(0, PFX_HIST + "bg") < 0)
      ObjectsDeleteAll(0, PFX_HIST);
   ArrayResize(g_hUsed, 0);

   string title = "HISTORY HARI INI" + (TodayAllSymbols ? "" : " " + _Symbol);
   string cnt   = (g_hCount > nRow) ? StringFormat("%d dari %d trade", nRow, g_hCount)
                                    : StringFormat("%d trade", g_hCount);
   string none  = "Belum ada trade yang ditutup hari ini.";
   int    wr    = (g_hCount > 0) ? (int)MathRound(100.0 * g_hWin / g_hCount) : 0;
   string stats = StringFormat("Menang %d | Kalah %d | Winrate %d%%", g_hWin, g_hLoss, wr);

   // kolom: lebar = isi terpanjang; kolom simbol hanya kalau TodayAllSymbols
   string hd[7]     = {"Jam", "Simbol", "Arah", "Lot", "Entry -> Exit", "P/L", "Sebab"};
   bool   alignR[7] = {false, false, false, true, false, true, false};   // kolom rata kanan
   bool   useCol[7] = {true, true, true, true, true, true, true};       // kolom yang tampil
   useCol[1] = TodayAllSymbols;
   int    cw[7], cx[7];   // lebar & sisi kiri tiap kolom (piksel dari tepi kiri chart)
   for(int j = 0; j < 7; j++)
      cw[j] = TextW(hd[j]);
   for(int i = 0; i < nRow; i++)
      for(int j = 0; j < 7; j++)
         cw[j] = MathMax(cw[j], TextW(HistCell(i, j)));
   cw[5] = MathMax(cw[5], TextW(Money(g_hTotal)));   // total di footer rata kanan dengan kolom P/L
   int x = x0 + pad;
   for(int j = 0; j < 7; j++)
     {
      cx[j] = x;
      if(useCol[j])
         x += cw[j] + cg;
     }
   int tableW = x - cg - (x0 + pad);

   // ukuran panel
   int w = TextW(title) + cg + TextW(cnt);
   if(empty)
      w = MathMax(w, TextW(none));
   else
      w = MathMax(w, MathMax(tableW, TextW(stats)));
   w += 2 * pad;
   int h = pad + pad / 2 + lh;   // judul
   if(empty)
      h += lh;
   else
      h += lh + 2 * sep + nRow * lh + 2 * sep + 2 * lh;   // kepala kolom, baris, total, statistik

   int top = mar + h;   // jarak tepi bawah chart ke sisi atas panel; sisi bawah sejajar kartu
   HistRect("bg", x0, top, w, h, Card_BgColor, Card_BorderColor);

   int y = pad;   // jarak sisi atas panel ke sisi atas baris
   HistText("t0", ANCHOR_LEFT_UPPER, x0 + pad, top - y, title, Card_HeaderColor);
   HistText("t1", ANCHOR_RIGHT_UPPER, x0 + w - pad, top - y, cnt, Card_KeyColor);
   y += lh;
   if(empty)
     {
      HistText("e0", ANCHOR_LEFT_UPPER, x0 + pad, top - y, none, Card_KeyColor);
      y += lh;
     }
   else
     {
      for(int j = 0; j < 7; j++)
         if(useCol[j])
            HistText("h" + IntegerToString(j), alignR[j] ? ANCHOR_RIGHT_UPPER : ANCHOR_LEFT_UPPER,
                     alignR[j] ? cx[j] + cw[j] : cx[j], top - y, hd[j], Card_KeyColor);
      y += lh;
      y += sep;
      HistRect("s0", x0 + pad, top - (y - sep / 2), w - 2 * pad, 1, Card_BorderColor, Card_BorderColor);
      y += sep;
      for(int i = 0; i < nRow; i++)
        {
         for(int j = 0; j < 7; j++)
            if(useCol[j])
               HistText("r" + IntegerToString(i) + "c" + IntegerToString(j),
                        alignR[j] ? ANCHOR_RIGHT_UPPER : ANCHOR_LEFT_UPPER, alignR[j] ? cx[j] + cw[j] : cx[j],
                        top - y, HistCell(i, j), HistCellColor(i, j));
         y += lh;
        }
      y += sep;
      HistRect("s1", x0 + pad, top - (y - sep / 2), w - 2 * pad, 1, Card_BorderColor, Card_BorderColor);
      y += sep;
      HistText("f0", ANCHOR_LEFT_UPPER, x0 + pad, top - y, "Total", Card_KeyColor);
      HistText("f1", ANCHOR_RIGHT_UPPER, cx[5] + cw[5], top - y, Money(g_hTotal), Neutral(PLColor(g_hTotal)));
      y += lh;
      HistText("f2", ANCHOR_LEFT_UPPER, x0 + pad, top - y, stats, Card_TextColor);
      y += lh;
     }
   HistSweep();
   g_histW = w;
   g_histH = h;
  }

// dipanggil tiap UpdatePL setelah kartu & tombol digambar (zona keduanya sudah diketahui).
// Panel OFF -> semua objeknya dihapus. Objek hanya disentuh kalau data / posisi berubah.
void HistDraw()
  {
   if(!g_histOn)
     {
      if(ObjectFind(0, PFX_HIST + "bg") >= 0)
         ObjectsDeleteAll(0, PFX_HIST);
      g_histKey   = "";
      g_histTop   = 0;
      g_histBot   = 0;
      g_histRight = 0;
      return;
     }

   int chH  = (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS, 0);
   int lh   = LineHeight();
   int sep  = MathMax(lh / 3, 3);
   int pad  = (int)MathRound(10 * ScreenDpi() / 96.0);
   int mar  = PANEL_MARGIN;
   // di kanan kartu; slot tombol yang lebih lebar dari kartu ikut dihindari. Slot dipakai (bukan
   // tombol yang tampil) supaya panel tidak bergeser saat tombol posisi muncul / hilang
   int left = MathMax(g_cardBot > 0 ? g_cardRight : 0, g_btnSlotRight);
   int x0   = (left > 0) ? left + mar : mar;

   // baris trade yang muat di tinggi chart (judul, kepala kolom, total, statistik, 2 pemisah)
   int fixH = pad + pad / 2 + 4 * lh + 4 * sep;
   int nRow = MathMax(0, MathMin(ArraySize(g_hTime), (chH - 2 * mar - fixH) / MathMax(lh, 1)));

   string key = StringFormat("%d|%d|%d|%d", g_histVer, x0, lh, nRow);
   if(key != g_histKey || ObjectFind(0, PFX_HIST + "bg") < 0)
     {
      HistRender(x0, nRow);
      g_histKey = key;
     }

   // zona panel (piksel dari atas chart) supaya label garis harga tidak menimpanya
   g_histTop   = chH - (mar + g_histH);
   g_histBot   = chH - mar;
   g_histRight = x0 + g_histW;
  }

//====================================================================
//  LABEL GARIS HARGA (posisi / pending / SL / TP)
//  Dikumpulkan dulu selama UpdatePL, lalu ditata SETELAH kartu digambar:
//  - label yang berdekatan didorong supaya tidak saling menumpuk
//  - label yang menabrak kartu info / baris tombol / panel history (chart sempit) digeser ke kanannya
//====================================================================
string g_llName[];
double g_llPrice[];
string g_llText[];
color  g_llClr[];

void LineLabelReset()
  {
   ArrayResize(g_llName, 0);
   ArrayResize(g_llPrice, 0);
   ArrayResize(g_llText, 0);
   ArrayResize(g_llClr, 0);
  }

// teks di ujung kanan sebuah garis harga; baru digambar oleh LineLabelsDraw()
void LineLabelAdd(const string name, const double price, const string text, const color clr)
  {
   int k = ArraySize(g_llName);
   ArrayResize(g_llName, k + 1);
   ArrayResize(g_llPrice, k + 1);
   ArrayResize(g_llText, k + 1);
   ArrayResize(g_llClr, k + 1);
   g_llName[k]  = name;
   g_llPrice[k] = price;
   g_llText[k]  = text;
   g_llClr[k]   = clr;
  }

void HideLabel(const string name)
  {
   if(ObjectFind(0, name) >= 0)
      ObjectSetInteger(0, name, OBJPROP_TIMEFRAMES, OBJ_NO_PERIODS);
  }

// tinggi satu label garis + sedikit jarak (piksel)
int LineLabelH()
  {
   return((int)MathRound(PL_FontSize * ScreenDpi() / 72.0 * 1.35));
  }

// true kalau pita vertikal [top, bot] mengenai zona [zTop, zBot]
bool HitsZone(const int top, const int bot, const int zTop, const int zBot)
  {
   return(zBot > zTop && top < zBot && bot > zTop);
  }

void LineLabelsDraw(const int chartH)
  {
   int n = ArraySize(g_llName);
   if(n == 0)
      return;

   datetime tm  = iTime(_Symbol, _Period, 0);
   int      lh  = LineLabelH();
   int      gap = (int)MathRound(8 * ScreenDpi() / 96.0);   // jarak label ke sisi kanan kartu / tombol
   int      idx[];
   int      yb[];                                          // sisi bawah label (piksel dari atas)
   ArrayResize(idx, n);
   ArrayResize(yb, n);

   // 1. posisi asli: sisi bawah label 1 piksel di atas garisnya
   int m = 0;
   for(int i = 0; i < n; i++)
     {
      int x = 0, y = 0;
      if(!ChartTimePriceToXY(0, 0, tm, g_llPrice[i], x, y) || y < 0 || y > chartH)
        {
         HideLabel(g_llName[i]);   // garis sedang di luar layar
         continue;
        }
      idx[m] = i;
      yb[m]  = y - 1;
      m++;
     }
   if(m == 0)
      return;

   // 2. urutkan dari atas ke bawah layar
   for(int i = 1; i < m; i++)
     {
      int ki = idx[i], ky = yb[i], j = i - 1;
      while(j >= 0 && yb[j] > ky)
        {
         idx[j + 1] = idx[j];
         yb[j + 1]  = yb[j];
         j--;
        }
      idx[j + 1] = ki;
      yb[j + 1]  = ky;
     }

   // 3. label yang bertumpuk didorong ke bawah; kalau lewat bawah chart, rombongan naik
   for(int i = 1; i < m; i++)
      if(yb[i] < yb[i - 1] + lh)
         yb[i] = yb[i - 1] + lh;
   if(yb[m - 1] > chartH)
     {
      yb[m - 1] = chartH;
      for(int i = m - 2; i >= 0; i--)
         if(yb[i] > yb[i + 1] - lh)
            yb[i] = yb[i + 1] - lh;
     }

   // 4. label rata kanan chart. Kalau sejajar kartu / baris tombol / panel history (kiri bawah) DAN
   //    sampai menabraknya (chart sempit), label pindah ke sebelah kanannya, tetap di garisnya
   int chartW = (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS, 0);
   for(int i = 0; i < m; i++)
     {
      int top     = yb[i] - lh, bot = yb[i];
      int k       = idx[i];
      int minLeft = 0;   // sisi kiri label paling kiri yang masih aman (dari tepi kiri chart)
      if(HitsZone(top, bot, g_cardTop, g_cardBot))
         minLeft = MathMax(minLeft, g_cardRight + gap);
      if(HitsZone(top, bot, g_btnTop, g_btnBot))
         minLeft = MathMax(minLeft, g_btnRight + gap);
      if(HitsZone(top, bot, g_histTop, g_histBot))
         minLeft = MathMax(minLeft, g_histRight + gap);
      if(minLeft > 0 && chartW - 6 - TextW(g_llText[k]) < minLeft)
         SetLabel(g_llName[k], CORNER_LEFT_UPPER, ANCHOR_LEFT_LOWER, minLeft, yb[i], g_llText[k], g_llClr[k]);
      else
         SetLabel(g_llName[k], CORNER_RIGHT_UPPER, ANCHOR_RIGHT_LOWER, 6, yb[i], g_llText[k], g_llClr[k]);
     }
  }

// hapus label milik posisi / order yang sudah tidak ada
void CleanupLabels(const string prefix, const ulong &tickets[])
  {
   for(int i = ObjectsTotal(0, 0, OBJ_LABEL) - 1; i >= 0; i--)
     {
      string name = ObjectName(0, i, 0, OBJ_LABEL);
      if(StringFind(name, prefix) != 0)
         continue;
      ulong t = (ulong)StringToInteger(StringSubstr(name, StringLen(prefix)));
      bool found = false;
      for(int k = 0; k < ArraySize(tickets); k++)
         if(tickets[k] == t)
           {
            found = true;
            break;
           }
      if(!found)
         ObjectDelete(0, name);
     }
  }

// label di garis SL & TP: berapa untung/rugi kalau garis itu tersentuh
void DrawLevelLabels(const ulong t, const bool hasSL, const double sl, const double pSL,
                     const bool hasTP, const double tp, const double pTP,
                     ulong &slT[], ulong &tpT[])
  {
   double bal = AccountInfoDouble(ACCOUNT_BALANCE);
   if(hasSL)
     {
      string s = "SL ";
      if(ShowLinePrice)
         s += PriceText(sl) + " | ";
      s += Money(pSL);
      if(bal > 0)
         s += " (" + Signed(pSL / bal * 100.0, 1) + "%)";
      LineLabelAdd(PFX_SL + IntegerToString((long)t), sl, s, PLColor(pSL));
      int k = ArraySize(slT);
      ArrayResize(slT, k + 1);
      slT[k] = t;
     }
   if(hasTP)
     {
      string s = "TP ";
      if(ShowLinePrice)
         s += PriceText(tp) + " | ";
      s += Money(pTP);
      if(bal > 0)
         s += " (" + Signed(pTP / bal * 100.0, 1) + "%)";
      LineLabelAdd(PFX_TP + IntegerToString((long)t), tp, s, PLColor(pTP));
      int k = ArraySize(tpT);
      ArrayResize(tpT, k + 1);
      tpT[k] = t;
     }
  }

// teks risk & R:R untuk satu posisi / pending order
string RiskText(const bool hasSL, const double pSL, const bool hasTP, const double pTP)
  {
   if(!hasSL)
      return("TANPA SL");
   if(NormalizeDouble(pSL, 2) >= 0)
      return("SL " + Money(pSL) + " aman");
   double bal = AccountInfoDouble(ACCOUNT_BALANCE);
   string s = "risk " + Money(pSL);
   if(bal > 0)
      s += " (" + DoubleToString(-pSL / bal * 100.0, 1) + "%)";
   if(hasTP && pTP > 0)
      s += " | R:R " + DoubleToString(pTP / -pSL, 1);
   return(s);
  }

// baris seksi POSISI di kartu: satu baris per posisi (arah, lot, entry, floating), urut dari posisi
// paling lama, maksimal Card_PosRows baris (sisanya digabung jadi "+n lainnya"), lalu baris Total
// kalau > 1 posisi. Kolom uang dibuat sama lebar supaya kolom harga entry lurus.
void CardPosRows(const bool &buy[], const double &vol[], const double &entry[], const double &pl[], const long &tm[],
                 const double total)
  {
   int n = ArraySize(pl);
   int ord[];
   ArrayResize(ord, n);
   for(int i = 0; i < n; i++)   // insertion sort indeks menurut jam buka
     {
      int j = i - 1;
      while(j >= 0 && tm[ord[j]] > tm[i])
        {
         ord[j + 1] = ord[j];
         j--;
        }
      ord[j + 1] = i;
     }
   int shown = MathMin(n, MathMax(Card_PosRows, 0));
   int w     = 0;   // lebar kolom uang (karakter)
   for(int i = 0; i < shown; i++)
      w = MathMax(w, StringLen(Money(pl[ord[i]])));
   for(int i = 0; i < shown; i++)
     {
      int k = ord[i];
      CardRow(StringFormat("%s %.2f", buy[k] ? "BUY" : "SELL", vol[k]),
              "@" + PriceText(entry[k]) + "  " + PadLeft(Money(pl[k]), w), PLColor(pl[k]));
     }
   if(n > shown)
     {
      double rest = 0;
      for(int i = shown; i < n; i++)
         rest += pl[ord[i]];
      CardRow(StringFormat("+%d lainnya", n - shown), Money(rest), PLColor(rest));
     }
   if(n > 1 || shown == 0)
      CardRow("Total", Money(total), PLColor(total));
  }

void UpdatePL()
  {
   int    digits = (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS);
   int    chartH = (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS, 0);
   double totPL = 0, totTP = 0, totSL = 0, totVol = 0;
   int    n = 0;
   bool   allTP = true, allSL = true;
   ulong  posTickets[];
   ulong  ordTickets[];
   ulong  slTickets[];
   ulong  tpTickets[];
   bool   pBuy[];                   // rincian posisi untuk baris Floating di kartu
   double pVol[], pEntry[], pPL[];
   long   pTime[];

   LineLabelReset();

//--- posisi terbuka
   for(int i = PositionsTotal() - 1; i >= 0; i--)
     {
      ulong t = PositionGetTicket(i);
      if(t == 0 || PositionGetString(POSITION_SYMBOL) != _Symbol)
         continue;

      double vol   = PositionGetDouble(POSITION_VOLUME);
      double entry = PositionGetDouble(POSITION_PRICE_OPEN);
      double cur   = PositionGetDouble(POSITION_PRICE_CURRENT);
      double sl    = PositionGetDouble(POSITION_SL);
      double tp    = PositionGetDouble(POSITION_TP);
      double pl    = PositionGetDouble(POSITION_PROFIT) + PositionGetDouble(POSITION_SWAP);
      bool   isBuy = (PositionGetInteger(POSITION_TYPE) == POSITION_TYPE_BUY);
      long   openMs = PositionGetInteger(POSITION_TIME_MSC);
      ENUM_ORDER_TYPE ot = isBuy ? ORDER_TYPE_BUY : ORDER_TYPE_SELL;

      double pTP = 0, pSL = 0;
      bool   hasTP = (tp > 0 && OrderCalcProfit(ot, _Symbol, vol, entry, tp, pTP));
      bool   hasSL = (sl > 0 && OrderCalcProfit(ot, _Symbol, vol, entry, sl, pSL));
      if(hasTP)
         totTP += pTP;
      else
         allTP = false;
      if(hasSL)
         totSL += pSL;
      else
         allSL = false;

      totPL  += pl;
      totVol += vol;
      n++;

      int k = ArraySize(posTickets);
      ArrayResize(posTickets, k + 1);
      posTickets[k] = t;

      ArrayResize(pBuy, k + 1);
      ArrayResize(pVol, k + 1);
      ArrayResize(pEntry, k + 1);
      ArrayResize(pPL, k + 1);
      ArrayResize(pTime, k + 1);
      pBuy[k]   = isBuy;
      pVol[k]   = vol;
      pEntry[k] = entry;
      pPL[k]    = pl;
      pTime[k]  = openMs;

      if(ShowPLLine)
        {
         double move = isBuy ? cur - entry : entry - cur;   // gerak harga searah posisi
         string txt  = Money(pl) + " (" + Signed(move, digits) + ") | " + RiskText(hasSL, pSL, hasTP, pTP);
         if(ShowLinePrice)
            txt = (isBuy ? "BUY " : "SELL ") + PriceText(entry) + " | " + txt;
         LineLabelAdd(PFX_POS + IntegerToString((long)t), entry, txt, PLColor(pl));
        }
      if(ShowSLTPLine)
         DrawLevelLabels(t, hasSL, sl, pSL, hasTP, tp, pTP, slTickets, tpTickets);
     }
   CleanupLabels(PFX_POS, posTickets);

//--- pending order: risk & R:R sebelum terjemput
   if(ShowPLLine || ShowSLTPLine)
      for(int i = OrdersTotal() - 1; i >= 0; i--)
        {
         ulong t = OrderGetTicket(i);
         if(t == 0 || OrderGetString(ORDER_SYMBOL) != _Symbol)
            continue;
         ENUM_ORDER_TYPE type = (ENUM_ORDER_TYPE)OrderGetInteger(ORDER_TYPE);
         bool isBuy  = (type == ORDER_TYPE_BUY_LIMIT  || type == ORDER_TYPE_BUY_STOP  || type == ORDER_TYPE_BUY_STOP_LIMIT);
         bool isSell = (type == ORDER_TYPE_SELL_LIMIT || type == ORDER_TYPE_SELL_STOP || type == ORDER_TYPE_SELL_STOP_LIMIT);
         if(!isBuy && !isSell)
            continue;

         double price = OrderGetDouble(ORDER_PRICE_OPEN);
         double entry = (type == ORDER_TYPE_BUY_STOP_LIMIT || type == ORDER_TYPE_SELL_STOP_LIMIT)
                        ? OrderGetDouble(ORDER_PRICE_STOPLIMIT) : price;
         double vol   = OrderGetDouble(ORDER_VOLUME_CURRENT);
         double sl    = OrderGetDouble(ORDER_SL);
         double tp    = OrderGetDouble(ORDER_TP);
         ENUM_ORDER_TYPE ot = isBuy ? ORDER_TYPE_BUY : ORDER_TYPE_SELL;

         double pTP = 0, pSL = 0;
         bool   hasTP = (tp > 0 && OrderCalcProfit(ot, _Symbol, vol, entry, tp, pTP));
         bool   hasSL = (sl > 0 && OrderCalcProfit(ot, _Symbol, vol, entry, sl, pSL));

         int k = ArraySize(ordTickets);
         ArrayResize(ordTickets, k + 1);
         ordTickets[k] = t;

         if(ShowPLLine)
           {
            string head = "pending";
            if(ShowLinePrice)
              {
               head = PendingName(type) + " " + PriceText(price);
               if(type == ORDER_TYPE_BUY_STOP_LIMIT || type == ORDER_TYPE_SELL_STOP_LIMIT)
                  head += " -> " + PriceText(entry);   // stop limit: harga picu -> harga limit
              }
            LineLabelAdd(PFX_ORD + IntegerToString((long)t), price, head + " | " + RiskText(hasSL, pSL, hasTP, pTP),
                         clrKhaki);
           }
         if(ShowSLTPLine)
            DrawLevelLabels(t, hasSL, sl, pSL, hasTP, tp, pTP, slTickets, tpTickets);
        }
   if(ShowPLLine)
      CleanupLabels(PFX_ORD, ordTickets);
   else
      ObjectsDeleteAll(0, PFX_ORD);   // ShowPLLine mati -> label pending dihapus
   CleanupLabels(PFX_SL, slTickets);
   CleanupLabels(PFX_TP, tpTickets);

//--- kartu info kiri bawah
   CardReset();

   // rem harian aktif: spanduk merah paling atas
   if(Guard_Enable && g_locked)
     {
      CardBanner("REM HARIAN AKTIF - " + (Guard_Block ? "ENTRY DIKUNCI" : "STOP TRADING"), PL_ColorDn);
      CardBanner(LockReason() + " | buka lagi " + LocalHHMM(g_lockDay + 86400), PL_ColorDn);
     }
   // rugi floating lewat batas: spanduk oranye, hanya peringatan
   else if(Guard_Enable && g_warnLoss)
     {
      CardBanner("PERINGATAN: RUGI HARI INI LEWAT BATAS", clrOrange);
      CardBanner("rugi " + Signed(DayPctWithFloating(), 2) + "% / batas -" + DoubleToString(Guard_MaxLossPct, 1) +
                 "% | belum dikunci", clrOrange);
     }

   // akun: balance & equity saja. Floating ada di seksi POSISI (simbol ini) dan ikut di baris
   // Running seksi HARI INI (semua simbol kalau TodayAllSymbols ON)
   if(ShowPL)
     {
      CardHeader("AKUN");
      CardRow("Balance", Amount(AccountInfoDouble(ACCOUNT_BALANCE)), Card_TextColor);
      CardRow("Equity", Amount(AccountInfoDouble(ACCOUNT_EQUITY)), Card_TextColor);
     }

   // posisi simbol ini: satu baris per posisi (floating = profit + swap, sama dengan label garis
   // entry), Total kalau > 1 posisi, lalu untung kalau semua kena TP / rugi kalau semua kena SL
   if(ShowPL && n > 0)
     {
      CardHeaderR("POSISI " + _Symbol, n > 1 ? StringFormat("%d posisi | %.2f lot", n, totVol) : "",
                  Card_HeaderColor);
      CardPosRows(pBuy, pVol, pEntry, pPL, pTime, totPL);
      CardRow("Ke TP", allTP ? Money(totTP) : "-", allTP ? PLColor(totTP) : Card_TextColor);
      CardRow("Ke SL", allSL ? Money(totSL) : "-", allSL ? PLColor(totSL) : Card_TextColor);
     }

   // hari ini: P/L tutup & running masing-masing satu baris ($  %  Rp) dengan kolom lurus;
   // jumlah trade & target harian di judul seksi
   bool showLimit = (Guard_Enable && !g_locked && Guard_MaxLossPct > 0);
   if(ShowToday || showLimit)
     {
      bool   hit   = (ShowToday && DailyTargetPct > 0 && g_todayPct >= DailyTargetPct);   // target tercapai (P/L tutup)
      string right = "";
      if(ShowToday)
        {
         right = IntegerToString(g_todayTrades) + " trade";
         if(DailyTargetPct > 0)
           {
            int td = (MathAbs(DailyTargetPct - MathRound(DailyTargetPct)) < 1e-9) ? 0 : 1;
            right += " | target " + DoubleToString(DailyTargetPct, td) + "%" + (hit ? " TERCAPAI" : "");
           }
        }
      CardHeaderR("HARI INI", right, hit ? clrGold : Card_HeaderColor);
      if(ShowToday)
        {
         bool idr = (IDR_Rate > 0 && AccountInfoString(ACCOUNT_CURRENCY) == "USD");
         // running = P/L tutup + floating posisi yang masih terbuka (cakupan sama dengan rem harian).
         // Hanya tampil kalau ada posisi terbuka; tanpa posisi, running = P/L tutup.
         bool   hasOpen = (TodayAllSymbols ? PositionsTotal() > 0 : n > 0);
         double running = hasOpen ? g_todayPL + FloatingScope() : 0;
         double runPct  = hasOpen ? DayPctWithFloating() : 0;
         string m1 = Money(g_todayPL);
         string p1 = Signed(g_todayPct, 2) + "%";
         string r1 = idr ? Rupiah(g_todayPL) : "";
         string m2 = hasOpen ? Money(running) : "";
         string p2 = hasOpen ? Signed(runPct, 2) + "%" : "";
         string r2 = (hasOpen && idr) ? Rupiah(running) : "";
         int    wm = MathMax(StringLen(m1), StringLen(m2));
         int    wp = MathMax(StringLen(p1), StringLen(p2));
         int    wr = MathMax(StringLen(r1), StringLen(r2));
         CardRow("Tutup", PadLeft(m1, wm) + "  " + PadLeft(p1, wp) + (idr ? "  " + PadLeft(r1, wr) : ""),
                 hit ? clrGold : PLColor(g_todayPL));
         if(hasOpen)
           {
            color rclr = PLColor(running);
            if(DailyTargetPct > 0 && runPct >= DailyTargetPct)
               rclr = clrGold;   // kalau semua ditutup sekarang, target harian tercapai
            CardRow("Running", PadLeft(m2, wm) + "  " + PadLeft(p2, wp) + (idr ? "  " + PadLeft(r2, wr) : ""), rclr);
           }
        }
      if(showLimit)
        {
         double base  = AccountInfoDouble(ACCOUNT_BALANCE) - g_todayPL;
         double limit = base * Guard_MaxLossPct / 100.0;
         double left  = limit + g_todayPL + FloatingScope();   // sisa jatah rugi hari ini
         color  clr   = (left < limit * 0.3) ? clrOrange : Card_TextColor;
         CardRow("Batas rugi", "-" + DoubleToString(Guard_MaxLossPct, 1) + "% (" + Money(-limit) +
                 ") | sisa $" + DoubleToString(MathMax(left, 0), 2), clr);
        }
     }

   // pasar
   if(ShowSpreadCandle || ShowSessions || ShowNews)
     {
      CardHeader("PASAR");
      if(ShowSpreadCandle)
        {
         double spr  = SymbolInfoDouble(_Symbol, SYMBOL_ASK) - SymbolInfoDouble(_Symbol, SYMBOL_BID);
         bool   wide = (spr >= Spread_Warn);
         CardRow("Spread", (wide ? "LEBAR $" : "$") + DoubleToString(spr, 2), wide ? PL_ColorDn : Card_TextColor);
         CardRow("Candle", CandleText(), Card_TextColor);
        }
      if(ShowSessions)
        {
         string txt = "", nxt = "";
         color  clr = clrSilver, nclr = clrSilver;
         SessionLines(txt, clr, nxt, nclr);
         CardRow("Sesi", AfterPrefix(txt, "Sesi "), Neutral(clr));
         if(nxt != "")
            CardRow("Berikutnya", AfterPrefix(nxt, "Berikutnya "), Neutral(nclr));
        }
      if(ShowNews)
        {
         color  clr = clrSilver;
         string txt = NewsText(clr);
         if(StringFind(txt, "BERITA RILIS: ") == 0)
            txt = "RILIS " + StringSubstr(txt, 14);
         else if(StringFind(txt, "Berita: ") == 0)
            txt = StringSubstr(txt, 8);
         else if(StringFind(txt, "Berita " + News_Currency + ": ") == 0)
            txt = "tidak ada " + News_Currency + " high-impact s/d 3 hari";
         else
            txt = AfterPrefix(txt, "Berita ");
         CardRow("Berita", txt, Neutral(clr));
        }
     }

   int cardTop = CardDraw();   // jarak tepi bawah chart ke sisi atas kartu
   DrawButtons(cardTop);
   HistDraw();                 // panel history di kanan kartu (zona kartu & slot tombol sudah diketahui)
   LineLabelsDraw(chartH);     // terakhir: zona kartu, tombol & panel history sudah diketahui
   ChartRedraw(0);
  }

//====================================================================
//  TOMBOL CLOSE ALL
//====================================================================
bool InScope(const string sym)
  {
   return(CloseAll_AllSymbols || sym == _Symbol);
  }

void CountScope(int &nPos, int &nOrd, double &pl)
  {
   nPos = 0;
   nOrd = 0;
   pl   = 0;
   for(int i = PositionsTotal() - 1; i >= 0; i--)
     {
      ulong t = PositionGetTicket(i);
      if(t == 0 || !InScope(PositionGetString(POSITION_SYMBOL)))
         continue;
      nPos++;
      pl += PositionGetDouble(POSITION_PROFIT) + PositionGetDouble(POSITION_SWAP);
     }
   if(CloseAll_Pending)
      for(int i = OrdersTotal() - 1; i >= 0; i--)
        {
         ulong t = OrderGetTicket(i);
         if(t == 0 || !InScope(OrderGetString(ORDER_SYMBOL)))
            continue;
         nOrd++;
        }
  }

// satu tombol di pojok kiri bawah; x = jarak tepi kiri chart ke sisi kiri tombol,
// y = jarak tepi BAWAH chart ke sisi ATAS tombol
void DrawButton(const string name, const int x, const int y, const int w, const int h, const string text,
                const color bg, const color fg, const color border)
  {
   if(ObjectFind(0, name) < 0)
     {
      ObjectCreate(0, name, OBJ_BUTTON, 0, 0, 0);
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
      ObjectSetString(0, name, OBJPROP_FONT, "Arial Bold");
      ObjectSetInteger(0, name, OBJPROP_FONTSIZE, 9);
      ObjectSetInteger(0, name, OBJPROP_STATE, false);
     }
   ObjectSetInteger(0, name, OBJPROP_CORNER, CORNER_LEFT_LOWER);
   ObjectSetInteger(0, name, OBJPROP_BGCOLOR, bg);
   ObjectSetInteger(0, name, OBJPROP_COLOR, fg);
   ObjectSetInteger(0, name, OBJPROP_BORDER_COLOR, border);
   ObjectSetInteger(0, name, OBJPROP_ZORDER, 100);   // klik selalu jatuh ke tombol walau ada label di atasnya
   ObjectSetInteger(0, name, OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0, name, OBJPROP_YDISTANCE, y);
   ObjectSetInteger(0, name, OBJPROP_XSIZE, w);
   ObjectSetInteger(0, name, OBJPROP_YSIZE, h);
   ObjectSetString(0, name, OBJPROP_TEXT, text);
  }

// kotak isian PARTIAL. Teks hanya diisi saat dibuat (dan setelah selesai diketik di PartialEdited),
// posisi hanya diubah kalau berubah -> ketikan tidak tertimpa refresh tiap tick
void DrawPartialEdit(const int x, const int y, const int w, const int h)
  {
   if(ObjectFind(0, EDIT_PARTIAL) < 0)
     {
      ObjectCreate(0, EDIT_PARTIAL, OBJ_EDIT, 0, 0, 0);
      ObjectSetInteger(0, EDIT_PARTIAL, OBJPROP_CORNER, CORNER_LEFT_LOWER);
      ObjectSetInteger(0, EDIT_PARTIAL, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, EDIT_PARTIAL, OBJPROP_HIDDEN, true);
      ObjectSetInteger(0, EDIT_PARTIAL, OBJPROP_READONLY, false);
      ObjectSetInteger(0, EDIT_PARTIAL, OBJPROP_ALIGN, ALIGN_CENTER);
      ObjectSetInteger(0, EDIT_PARTIAL, OBJPROP_ZORDER, 100);
      ObjectSetString(0, EDIT_PARTIAL, OBJPROP_FONT, "Consolas");
      ObjectSetInteger(0, EDIT_PARTIAL, OBJPROP_FONTSIZE, 9);
      ObjectSetInteger(0, EDIT_PARTIAL, OBJPROP_BGCOLOR, Card_BgColor);
      ObjectSetInteger(0, EDIT_PARTIAL, OBJPROP_COLOR, Card_TextColor);
      ObjectSetInteger(0, EDIT_PARTIAL, OBJPROP_BORDER_COLOR, Card_BorderColor);
      ObjectSetString(0, EDIT_PARTIAL, OBJPROP_TOOLTIP, "Ketik 50% (persen tiap posisi) atau 0.05 (total lot), lalu Enter");
      ObjectSetString(0, EDIT_PARTIAL, OBJPROP_TEXT, PartialText());
     }
   if(ObjectGetInteger(0, EDIT_PARTIAL, OBJPROP_XDISTANCE) != x)
      ObjectSetInteger(0, EDIT_PARTIAL, OBJPROP_XDISTANCE, x);
   if(ObjectGetInteger(0, EDIT_PARTIAL, OBJPROP_YDISTANCE) != y)
      ObjectSetInteger(0, EDIT_PARTIAL, OBJPROP_YDISTANCE, y);
   if(ObjectGetInteger(0, EDIT_PARTIAL, OBJPROP_XSIZE) != w)
      ObjectSetInteger(0, EDIT_PARTIAL, OBJPROP_XSIZE, w);
   if(ObjectGetInteger(0, EDIT_PARTIAL, OBJPROP_YSIZE) != h)
      ObjectSetInteger(0, EDIT_PARTIAL, OBJPROP_YSIZE, h);
  }

// dua baris tombol di ATAS kartu (kiri bawah):
//   baris atas  : [PARTIAL][50%] [SET BE] [CLOSE ALL]          <- hanya muncul kalau ada posisi
//   baris bawah : [UPDATE EA] [AUTO BE ON/OFF] [TRAIL ON/OFF] [HISTORY ON/OFF]  <- selalu ada, tepat di atas kartu
// posisi masing-masing TETAP, jadi muncul/hilangnya tombol posisi tidak menggeser tombol lain
// base = jarak tepi bawah chart ke sisi atas kartu
void DrawButtons(const int base)
  {
   double sc    = ScreenDpi() / 96.0;
   int    h     = (int)MathRound(24 * sc);
   int    wC    = (int)MathRound(120 * sc);
   int    wB    = (int)MathRound(80 * sc);
   int    wP    = (int)MathRound(80 * sc);
   int    wE    = (int)MathRound(56 * sc);
   int    wA    = (int)MathRound(110 * sc);
   int    wT    = (int)MathRound(95 * sc);
   int    wU    = (int)MathRound(90 * sc);
   int    wH    = (int)MathRound(112 * sc);
   int    gap   = (int)MathRound(6 * sc);
   // baris bawah (pengaturan)
   int    yA    = base + gap + h;        // jarak tepi bawah chart ke sisi atas tombol
   int    xU    = PANEL_MARGIN;          // UPDATE EA: paling kiri, rata dengan kartu
   int    xA    = xU + wU + gap;         // AUTO BE
   int    xT    = xA + wA + gap;         // TRAIL
   int    xH    = xT + wT + gap;         // HISTORY: kanan TRAIL
   // baris atas (aksi posisi)
   int    yB    = yA + gap + h;
   int    xP    = PANEL_MARGIN;          // PARTIAL
   int    xE    = xP + wP + 2;           // kotak isian, menempel ke PARTIAL
   int    xB    = xE + wE + gap;         // SET BE
   int    xC    = xB + wB + gap;         // CLOSE ALL: paling kanan
   int    right = 0;
   bool   rowB  = false;
   int    nSym  = SymbolPositions();

   if(ShowPartialBtn && nSym > 0)
     {
      DrawButton(BTN_PARTIAL, xP, yB, wP, h, "PARTIAL", C'150,95,20', clrWhite, C'110,70,15');
      ObjectSetString(0, BTN_PARTIAL, OBJPROP_TOOLTIP,
                      "Tutup sebagian posisi sesuai isian di sebelahnya: " + PartialText() +
                      (g_partPct ? " dari tiap posisi" : " total, mulai dari posisi paling untung"));
      DrawPartialEdit(xE, yB, wE, h);
      right = MathMax(right, xE + wE);
      rowB  = true;
     }
   else
     {
      ObjectDelete(0, BTN_PARTIAL);
      ObjectDelete(0, EDIT_PARTIAL);
     }
   int y = yB;   // SET BE & CLOSE ALL di baris atas

   int    nPos, nOrd;
   double pl;
   CountScope(nPos, nOrd, pl);
   if(ShowCloseAll && (nPos > 0 || nOrd > 0))
     {
      DrawButton(BTN_CLOSE, xC, y, wC, h, StringFormat("CLOSE ALL (%d)", nPos + nOrd), clrFireBrick, clrWhite, clrMaroon);
      right = MathMax(right, xC + wC);
      rowB  = true;
     }
   else
      ObjectDelete(0, BTN_CLOSE);   // tidak ada yang bisa ditutup -> tombol disembunyikan

   if(ShowAutoBEBtn)
     {
      if(g_beOn)
         DrawButton(BTN_AUTOBE, xA, yA, wA, h, "AUTO BE: ON", C'0,120,80', clrWhite, C'0,85,55');
      else
         DrawButton(BTN_AUTOBE, xA, yA, wA, h, "AUTO BE: OFF", C'45,52,64', Card_KeyColor, Card_BorderColor);
      ObjectSetString(0, BTN_AUTOBE, OBJPROP_TOOLTIP,
                      StringFormat("Auto breakeven %s: SL ke entry + %.2f saat untung >= %.2f, sekali per posisi. Klik untuk %s.",
                                   g_beOn ? "ON" : "OFF", BE_Buffer, BE_Trigger, g_beOn ? "mematikan" : "menyalakan"));
      right = MathMax(right, xA + wA);
     }
   else
      ObjectDelete(0, BTN_AUTOBE);

   if(ShowTrailBtn)
     {
      if(g_tsOn)
         DrawButton(BTN_TRAIL, xT, yA, wT, h, "TRAIL: ON", C'0,120,80', clrWhite, C'0,85,55');
      else
         DrawButton(BTN_TRAIL, xT, yA, wT, h, "TRAIL: OFF", C'45,52,64', Card_KeyColor, Card_BorderColor);
      ObjectSetString(0, BTN_TRAIL, OBJPROP_TOOLTIP,
                      StringFormat("Trailing stop %s: mulai saat untung >= %.2f, SL %.2f di belakang harga. Klik untuk %s.",
                                   g_tsOn ? "ON" : "OFF", TS_Start, TS_Distance, g_tsOn ? "mematikan" : "menyalakan"));
      right = MathMax(right, xT + wT);
     }
   else
      ObjectDelete(0, BTN_TRAIL);

   if(ShowHistoryBtn)
     {
      if(g_histOn)
         DrawButton(BTN_HIST, xH, yA, wH, h, "HISTORY: ON", C'0,120,80', clrWhite, C'0,85,55');
      else
         DrawButton(BTN_HIST, xH, yA, wH, h, "HISTORY: OFF", C'45,52,64', Card_KeyColor, Card_BorderColor);
      ObjectSetString(0, BTN_HIST, OBJPROP_TOOLTIP,
                      g_histOn ? "Panel history trade hari ini tampil di kanan kartu info. Klik untuk menyembunyikan."
                               : "Klik untuk menampilkan panel history trade hari ini di kanan kartu info.");
      right = MathMax(right, xH + wH);
     }
   else
      ObjectDelete(0, BTN_HIST);

   if(ShowBEBtn && SymbolPositions() > 0)
     {
      DrawButton(BTN_BE, xB, y, wB, h, "SET BE", C'30,90,160', clrWhite, C'20,60,110');
      ObjectSetString(0, BTN_BE, OBJPROP_TOOLTIP,
                      "Geser SL ke titik impas sekarang (gabungan kalau >1 posisi searah) + buffer " +
                      DoubleToString(BE_Buffer, 2) + ". SL yang sudah lebih ketat tidak diubah.");
      right = MathMax(right, xB + wB);
      rowB  = true;
     }
   else
      ObjectDelete(0, BTN_BE);

   if(ShowUpdateBtn)
     {
      DrawButton(BTN_UPDATE, xU, yA, wU, h, "UPDATE EA", C'45,52,64', Card_TextColor, Card_BorderColor);
      right = MathMax(right, xU + wU);
     }
   else
      ObjectDelete(0, BTN_UPDATE);

   // catat zona tombol (piksel dari atas chart) supaya label garis harga tidak menimpanya
   int chH    = (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS, 0);
   g_btnTop   = (right > 0) ? chH - (rowB ? yB : yA) : 0;
   g_btnBot   = (right > 0) ? chH - yA + h : 0;
   g_btnRight = right;

   // sisi kanan semua slot tombol yang diaktifkan, tampil atau tidak: panel history ditaruh di
   // kanannya kalau lebih lebar dari kartu, tanpa bergeser saat tombol posisi muncul / hilang
   int slot = 0;
   if(ShowPartialBtn)
      slot = MathMax(slot, xE + wE);
   if(ShowBEBtn)
      slot = MathMax(slot, xB + wB);
   if(ShowCloseAll)
      slot = MathMax(slot, xC + wC);
   if(ShowUpdateBtn)
      slot = MathMax(slot, xU + wU);
   if(ShowAutoBEBtn)
      slot = MathMax(slot, xA + wA);
   if(ShowTrailBtn)
      slot = MathMax(slot, xT + wT);
   if(ShowHistoryBtn)
      slot = MathMax(slot, xH + wH);
   g_btnSlotRight = slot;
  }

//====================================================================
//  TOMBOL UPDATE EA
//  Menjalankan update.bat di folder EA ini (git pull + compile). Setelah
//  compile sukses MT5 sendiri memuat ulang EA di chart (REASON_RECOMPILE).
//====================================================================
// folder tempat .ex5 EA ini berada, mis. ...\MQL5\Experts\tuai-mt5-ea
string ProgramDir()
  {
   string p   = MQLInfoString(MQL_PROGRAM_PATH);
   int    pos = -1;
   int    k   = StringFind(p, "\\");
   while(k >= 0)
     {
      pos = k;
      k   = StringFind(p, "\\", k + 1);
     }
   return(pos >= 0 ? StringSubstr(p, 0, pos) : p);
  }

void UpdateClicked()
  {
   if(!MQLInfoInteger(MQL_DLLS_ALLOWED))
     {
      Alert("UPDATE EA butuh izin DLL: buka properti EA di chart (klik kanan > Expert Advisors > Properties), "
            + "centang 'Allow DLL imports', OK, lalu klik UPDATE EA lagi.");
      return;
     }

   string dir = ProgramDir();
   string bat = dir + "\\update.bat";
   string q   = "Tarik versi terbaru EA dari GitHub lalu compile?\n\n" + bat +
                "\n\nKalau compile sukses, EA di chart dimuat ulang otomatis. Posisi & order tidak disentuh.";
   if(MessageBox(q, "UPDATE EA", MB_YESNO | MB_ICONQUESTION) != IDYES)
     {
      Print("UPDATE EA dibatalkan.");
      return;
     }

   long r = ShellExecuteW(0, "open", bat, "", dir, 1);   // 1 = SW_SHOWNORMAL: jendela proses kelihatan
   if(r <= 32)
     {
      string why = (r == 2 || r == 3) ? "update.bat tidak ditemukan di " + dir + " - pasang EA dari folder repo tuai-mt5-ea"
                                      : "kode " + IntegerToString(r);
      Alert("UPDATE EA gagal dijalankan: " + why + ".");
      return;
     }
   PrintFormat("UPDATE EA: %s dijalankan. Tunggu jendela update selesai.", bat);
  }

// Compile dari command line (update.bat) TIDAK membuat MT5 memuat ulang EA yang sedang jalan
// (hanya compile dari MetaEditor yang memicu reload). Maka update.bat menaruh file tanda di
// MQL5\Files, dan EA memuat ulang dirinya sendiri: simpan template chart ini lalu terapkan lagi ->
// MT5 melepas EA dan memasangnya kembali dari .ex5 baru, dengan input yang sama.
// Hasil true = reload sedang berjalan (EA ini sebentar lagi dilepas).
bool CheckReload()
  {
   if(!FileIsExist(RELOAD_MARK))
      return(false);
   FileDelete(RELOAD_MARK);

   // objek EA jangan ikut tersimpan di template: kalau ikut, urutan gambarnya kacau setelah dimuat
   // ulang (latar kartu menutupi teks). EA versi baru menggambar semuanya lagi dari awal.
   ObjectsDeleteAll(0, PFX);
   g_cardDrawn = 0;

   if(ChartSaveTemplate(0, RELOAD_TPL) && ChartApplyTemplate(0, RELOAD_TPL + ".tpl"))
     {
      Print("UPDATE EA: versi baru sudah di-compile, EA dimuat ulang...");
      return(true);
     }
   string msg = "UPDATE EA: versi baru sudah di-compile tapi EA gagal dimuat ulang otomatis (error " +
                IntegerToString(GetLastError()) + "). Buka TPSL_Sound.mq5 di MetaEditor lalu tekan F7.";
   Print(msg);
   Alert(msg);
   return(false);
  }

//====================================================================
//  TOMBOL TRAIL ON/OFF
//  Status disimpan di Global Variable terminal supaya bertahan saat EA
//  di-update, ganti timeframe, atau MT5 restart. Kembali ke input
//  TS_Enable kalau input EA diubah atau EA dilepas lalu dipasang lagi.
//====================================================================
string TrailGV()
  {
   return("TPSL_TS_" + _Symbol + "_" + IntegerToString(AccountInfoInteger(ACCOUNT_LOGIN)));
  }

void TrailInit()
  {
   g_tsOn = TS_Enable;
   if(UninitializeReason() != REASON_PARAMETERS && GlobalVariableCheck(TrailGV()))
      g_tsOn = (GlobalVariableGet(TrailGV()) != 0.0);
   GlobalVariableSet(TrailGV(), g_tsOn ? 1.0 : 0.0);
  }

void TrailToggle()
  {
   g_tsOn = !g_tsOn;
   GlobalVariableSet(TrailGV(), g_tsOn ? 1.0 : 0.0);
   if(g_tsOn)
      PrintFormat("Trailing stop ON (tombol TRAIL): SL ikut digeser saat untung >= %.2f.", TS_Start);
   else
      Print("Trailing stop OFF (tombol TRAIL): SL yang sudah digeser tetap di tempatnya.");
  }

//====================================================================
//  TOMBOL AUTO BE ON/OFF
//  Sama seperti TRAIL: status disimpan di Global Variable terminal supaya
//  bertahan saat EA di-update, ganti timeframe, atau MT5 restart. Kembali ke
//  input BE_Enable kalau input EA diubah atau EA dilepas lalu dipasang lagi.
//  Tidak mempengaruhi tombol SET BE maupun SET BE otomatis setelah PARTIAL.
//====================================================================
string AutoBEGV()
  {
   return("TPSL_ABE_" + _Symbol + "_" + IntegerToString(AccountInfoInteger(ACCOUNT_LOGIN)));
  }

void AutoBEInit()
  {
   g_beOn = BE_Enable;
   if(UninitializeReason() != REASON_PARAMETERS && GlobalVariableCheck(AutoBEGV()))
      g_beOn = (GlobalVariableGet(AutoBEGV()) != 0.0);
   GlobalVariableSet(AutoBEGV(), g_beOn ? 1.0 : 0.0);
  }

void AutoBEToggle()
  {
   g_beOn = !g_beOn;
   GlobalVariableSet(AutoBEGV(), g_beOn ? 1.0 : 0.0);
   if(g_beOn)
      PrintFormat("Auto breakeven ON (tombol AUTO BE): SL ke entry + %.2f saat untung >= %.2f, sekali per posisi.",
                  BE_Buffer, BE_Trigger);
   else
      Print("Auto breakeven OFF (tombol AUTO BE): SL yang sudah di titik impas tetap di tempatnya.");
  }

//====================================================================
//  TOMBOL SET BE
//  Geser SL semua posisi simbol ini ke titik impas SEKARANG, tanpa menunggu
//  untung >= BE_Trigger. Dihitung per arah (BUY / SELL): titik impas GABUNGAN
//  = harga di mana total P/L posisi arah itu (termasuk swap & komisi masuk) = 0,
//  lalu ditambah BE_Buffer. Untuk 1 posisi hasilnya = harga entry (+ biaya);
//  untuk >1 posisi, rugi posisi yang minus ikut ditanggung posisi yang plus.
//  Hanya mengetatkan: SL yang sudah lebih baik dari titik impas tidak diubah.
//====================================================================
int SymbolPositions()
  {
   int c = 0;
   for(int i = PositionsTotal() - 1; i >= 0; i--)
     {
      ulong t = PositionGetTicket(i);
      if(t != 0 && PositionGetString(POSITION_SYMBOL) == _Symbol)
         c++;
     }
   return(c);
  }

// komisi + fee deal masuk sebuah posisi (biasanya negatif)
double EntryCommission(const long posId)
  {
   double c = 0;
   if(!HistorySelectByPosition(posId))
      return(0);
   for(int k = HistoryDealsTotal() - 1; k >= 0; k--)
     {
      ulong d = HistoryDealGetTicket(k);
      if(d == 0)
         continue;
      long e = HistoryDealGetInteger(d, DEAL_ENTRY);
      if(e == DEAL_ENTRY_IN || e == DEAL_ENTRY_INOUT)
         c += HistoryDealGetDouble(d, DEAL_COMMISSION) + HistoryDealGetDouble(d, DEAL_FEE);
     }
   return(c);
  }

// titik impas gabungan posisi satu arah di simbol ini.
// false kalau tidak ada posisi arah itu (cnt = 0) atau gagal menghitung (cnt > 0)
bool BasketBE(const bool buy, int &cnt, double &vol, double &be)
  {
   cnt = 0;
   vol = 0;
   be  = 0;
   double sumVE = 0, costs = 0;
   long   ids[];
   for(int i = PositionsTotal() - 1; i >= 0; i--)
     {
      ulong t = PositionGetTicket(i);
      if(t == 0 || PositionGetString(POSITION_SYMBOL) != _Symbol)
         continue;
      if((PositionGetInteger(POSITION_TYPE) == POSITION_TYPE_BUY) != buy)
         continue;
      double v = PositionGetDouble(POSITION_VOLUME);
      sumVE += v * PositionGetDouble(POSITION_PRICE_OPEN);
      vol   += v;
      costs += PositionGetDouble(POSITION_SWAP);
      int k = ArraySize(ids);
      ArrayResize(ids, k + 1);
      ids[k] = PositionGetInteger(POSITION_IDENTIFIER);
      cnt++;
     }
   if(cnt == 0 || vol <= 0)
      return(false);
   for(int k = 0; k < ArraySize(ids); k++)
      costs += EntryCommission(ids[k]);

   // uang per 1.0 gerak harga untuk 1 lot (XAUUSD biasanya $100)
   double p0 = SymbolInfoDouble(_Symbol, SYMBOL_BID), perUnit = 0;
   if(p0 <= 0 || !OrderCalcProfit(ORDER_TYPE_BUY, _Symbol, 1.0, p0, p0 + 1.0, perUnit) || perUnit <= 0)
      return(false);
   double avg = sumVE / vol;                // harga entry rata-rata tertimbang lot
   double adj = -costs / (vol * perUnit);   // biaya (negatif) -> titik impas bergeser menjauhi entry
   be = buy ? avg + adj : avg - adj;
   return(true);
  }

void SetBEClicked()
  {
   SetBE(true);
  }

// confirm = true: tampilkan konfirmasi Yes/No (tombol SET BE); false: langsung pasang (otomatis setelah PARTIAL)
bool SetBE(const bool confirm)
  {
   if(!TradeAllowed())
     {
      Alert("SET BE butuh tombol Algo Trading menyala + 'Allow Algo Trading' di properti EA.");
      return(false);
     }

   int    digits  = (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS);
   double point   = SymbolInfoDouble(_Symbol, SYMBOL_POINT);
   double tick    = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
   double minDist = (SymbolInfoInteger(_Symbol, SYMBOL_TRADE_STOPS_LEVEL) + 1) * point;
   double bid     = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   double ask     = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   if(tick <= 0)
      tick = point;

//--- hitung SL impas per arah (0 = BUY, 1 = SELL)
   bool   can[2]   = {false, false};
   double slNew[2] = {0, 0};
   string lines = "", nope = "";
   for(int d = 0; d < 2; d++)
     {
      bool   buy = (d == 0);
      int    cnt = 0;
      double vol = 0, be = 0;
      if(!BasketBE(buy, cnt, vol, be))
        {
         if(cnt > 0)
            nope += (buy ? "BUY" : "SELL") + string(": gagal menghitung titik impas.\n");
         continue;
        }
      // dibulatkan ke arah aman (BUY ke atas, SELL ke bawah) supaya tetap >= impas
      double sl = buy ? MathCeil((be + BE_Buffer) / tick) * tick : MathFloor((be - BE_Buffer) / tick) * tick;
      sl = NormalizeDouble(sl, digits);
      string head = StringFormat("%s %d posisi (%.2f lot): titik impas%s %s", buy ? "BUY" : "SELL", cnt, vol,
                                 cnt > 1 ? " gabungan" : "", DoubleToString(be, digits));
      bool valid = buy ? (sl <= bid - minDist) : (sl >= ask + minDist);
      if(valid)
        {
         can[d]   = true;
         slNew[d] = sl;
         lines   += head + "\n    SL -> " + DoubleToString(sl, digits) + " (+buffer " + DoubleToString(BE_Buffer, 2) + ")\n";
        }
      else
         nope += head + "\n    belum bisa: harga harus " + (buy ? "di atas " : "di bawah ") +
                 DoubleToString(buy ? sl + minDist : sl - minDist, digits) + ", sekarang " +
                 DoubleToString(buy ? bid : ask, digits) + "\n";
     }

   if(!can[0] && !can[1])
     {
      string msg = (nope == "") ? "Tidak ada posisi " + _Symbol + "." : "SL impas belum bisa dipasang:\n\n" + nope;
      Print("SET BE: " + msg);
      if(confirm)
         MessageBox(msg, "SET BE", MB_OK | MB_ICONINFORMATION);
      else if(nope != "")
         Alert("PARTIAL selesai, tapi SL impas untuk sisa posisi belum bisa dipasang (harga belum melewati titik impas). Detail di tab Experts.");
      return(false);
     }

   if(confirm)
     {
      string q = "Geser SL ke titik impas:\n\n" + lines;
      if(nope != "")
         q += "\nTidak diubah:\n" + nope;
      q += "\nSL yang sudah lebih ketat dari titik impas tidak diubah. Lanjut?";
      if(MessageBox(q, "SET BE", MB_YESNO | MB_ICONQUESTION) != IDYES)
        {
         Print("SET BE dibatalkan.");
         return(false);
        }
     }
   else if(nope != "")
      Print("SET BE setelah PARTIAL, sebagian belum bisa:\n" + nope);

//--- pasang
   int moved = 0, kept = 0, failed = 0;
   g_selfModUntil = GetTickCount() + 5000;   // tanpa bunyi "TP/SL digeser" untuk tiap posisi
   for(int i = PositionsTotal() - 1; i >= 0; i--)
     {
      ulong t = PositionGetTicket(i);
      if(t == 0 || PositionGetString(POSITION_SYMBOL) != _Symbol)
         continue;
      int d = (PositionGetInteger(POSITION_TYPE) == POSITION_TYPE_BUY) ? 0 : 1;
      if(!can[d])
         continue;
      double cur = PositionGetDouble(POSITION_SL);
      double tp  = PositionGetDouble(POSITION_TP);
      if(cur != 0.0 && (d == 0 ? cur >= slNew[d] : cur <= slNew[d]))
        {
         kept++;   // SL sudah lebih ketat dari titik impas -> biarkan
         MarkBEDone(t);
         continue;
        }
      if(trade.PositionModify(t, slNew[d], tp))
        {
         moved++;
         MarkBEDone(t);   // auto BE tidak memaksa lagi -> SL boleh digeser manual sesudahnya
        }
      else
        {
         failed++;
         PrintFormat("SET BE gagal #%I64u: %u %s", t, trade.ResultRetcode(), trade.ResultRetcodeDescription());
        }
     }
   PrintFormat("SET BE: %d SL digeser ke titik impas, %d sudah lebih ketat, %d gagal.", moved, kept, failed);
   if(moved > 0 && BE_Sound != "")
      PlaySound(BE_Sound);
   if(failed > 0)
      Alert(StringFormat("SET BE: %d posisi GAGAL digeser - cek tab Experts.", failed));
   return(moved + kept > 0);
  }

//====================================================================
//  TOMBOL PARTIAL + kotak isian
//  Kotak isian menerima persen ("50%") atau lot ("0.05"; koma juga boleh).
//  - persen : tutup X% dari SETIAP posisi simbol ini
//  - lot    : tutup total X lot, mulai dari posisi yang paling untung
//  Dibulatkan ke BAWAH ke step lot. Nilai disimpan di Global Variable (sama
//  seperti TRAIL). Setelah partial, sisa posisi bisa langsung SET BE.
//====================================================================
string PartGV()
  {
   return("TPSL_PART_" + _Symbol + "_" + IntegerToString(AccountInfoInteger(ACCOUNT_LOGIN)));
  }

// teks isian -> mode & nilai; false kalau tidak valid
bool ParsePartial(string s, bool &pct, double &val)
  {
   StringTrimLeft(s);
   StringTrimRight(s);
   StringToLower(s);
   StringReplace(s, ",", ".");
   StringReplace(s, "lot", "");
   StringReplace(s, " ", "");
   pct = (StringFind(s, "%") >= 0);
   StringReplace(s, "%", "");
   if(s == "")
      return(false);
   val = StringToDouble(s);
   if(pct)
      return(val > 0 && val <= 100);
   return(val > 0);
  }

string PartialText()
  {
   if(g_partPct)
      return(DoubleToString(g_partVal, (MathAbs(g_partVal - MathRound(g_partVal)) < 1e-9) ? 0 : 1) + "%");
   return(DoubleToString(g_partVal, 2));
  }

void PartialSave()
  {
   GlobalVariableSet(PartGV(), g_partPct ? g_partVal : -g_partVal);   // persen disimpan positif, lot negatif
  }

void PartialInit()
  {
   if(!ParsePartial(Partial_Default, g_partPct, g_partVal))
     {
      g_partPct = true;
      g_partVal = 50;
     }
   if(UninitializeReason() != REASON_PARAMETERS && GlobalVariableCheck(PartGV()))
     {
      double v = GlobalVariableGet(PartGV());
      if(v > 0)
        {
         g_partPct = true;
         g_partVal = v;
        }
      else if(v < 0)
        {
         g_partPct = false;
         g_partVal = -v;
        }
     }
   PartialSave();
  }

// kotak isian selesai diketik (Enter / klik di luar)
void PartialEdited()
  {
   string s   = ObjectGetString(0, EDIT_PARTIAL, OBJPROP_TEXT);
   bool   pct = true;
   double val = 0;
   if(ParsePartial(s, pct, val))
     {
      g_partPct = pct;
      g_partVal = val;
      PartialSave();
      PrintFormat("PARTIAL diatur ke %s (%s).", PartialText(),
                  g_partPct ? "persen dari tiap posisi" : "total lot, mulai dari posisi paling untung");
     }
   else
      PrintFormat("PARTIAL: isian '%s' tidak valid (contoh: 50%% atau 0.05). Tetap %s.", s, PartialText());
   ObjectSetString(0, EDIT_PARTIAL, OBJPROP_TEXT, PartialText());
   ChartRedraw(0);
  }

void PartialClicked()
  {
   if(!TradeAllowed())
     {
      Alert("PARTIAL butuh tombol Algo Trading menyala + 'Allow Algo Trading' di properti EA.");
      return;
     }

   double step   = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);
   double minVol = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
   int    digits = (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS);
   if(step <= 0)
      step = 0.01;
   if(minVol <= 0)
      minVol = step;
   int vd = (int)MathMax(0, MathCeil(-MathLog10(step) - 1e-9));   // jumlah desimal lot (0.01 -> 2)

//--- posisi simbol ini
   ulong  tk[];
   double vol[], pr[], op[];
   bool   bu[];
   int    n = 0;
   for(int i = PositionsTotal() - 1; i >= 0; i--)
     {
      ulong t = PositionGetTicket(i);
      if(t == 0 || PositionGetString(POSITION_SYMBOL) != _Symbol)
         continue;
      ArrayResize(tk, n + 1);
      ArrayResize(vol, n + 1);
      ArrayResize(pr, n + 1);
      ArrayResize(op, n + 1);
      ArrayResize(bu, n + 1);
      tk[n]  = t;
      vol[n] = PositionGetDouble(POSITION_VOLUME);
      pr[n]  = PositionGetDouble(POSITION_PROFIT) + PositionGetDouble(POSITION_SWAP);
      op[n]  = PositionGetDouble(POSITION_PRICE_OPEN);
      bu[n]  = (PositionGetInteger(POSITION_TYPE) == POSITION_TYPE_BUY);
      n++;
     }
   if(n == 0)
     {
      MessageBox("Tidak ada posisi " + _Symbol + ".", "PARTIAL", MB_OK | MB_ICONINFORMATION);
      return;
     }

//--- volume yang ditutup per posisi (dibulatkan ke bawah ke step lot)
   double cl[];
   ArrayResize(cl, n);
   ArrayInitialize(cl, 0);
   string note = "";
   if(g_partPct)
     {
      for(int i = 0; i < n; i++)
        {
         double c = MathFloor(vol[i] * g_partVal / 100.0 / step + 1e-9) * step;
         cl[i] = (c >= minVol - 1e-9) ? NormalizeDouble(c, vd) : 0;
        }
     }
   else
     {
      int ord[];
      ArrayResize(ord, n);
      for(int i = 0; i < n; i++)
         ord[i] = i;
      for(int i = 0; i < n - 1; i++)   // urutkan: paling untung dulu
         for(int j = i + 1; j < n; j++)
            if(pr[ord[j]] > pr[ord[i]])
              {
               int tmp = ord[i];
               ord[i]  = ord[j];
               ord[j]  = tmp;
              }
      double total = 0;
      for(int i = 0; i < n; i++)
         total += vol[i];
      double left = g_partVal;
      if(left > total + 1e-9)
        {
         note = "Diminta " + DoubleToString(g_partVal, vd) + " lot, total posisi hanya " +
                DoubleToString(total, vd) + " lot -> semua ditutup.\n\n";
         left = total;
        }
      for(int k = 0; k < n && left >= minVol - 1e-9; k++)
        {
         int    i = ord[k];
         double c = MathFloor(MathMin(left, vol[i]) / step + 1e-9) * step;
         if(c < minVol - 1e-9)
            continue;
         cl[i] = NormalizeDouble(c, vd);
         left -= cl[i];
        }
     }

//--- rincian untuk konfirmasi
   string lines = "", skip = "";
   double lock  = 0;
   int    todo  = 0;
   for(int i = 0; i < n; i++)
     {
      string head = (bu[i] ? "BUY " : "SELL ") + DoubleToString(vol[i], vd) + " @" + DoubleToString(op[i], digits);
      if(cl[i] <= 0)
        {
         skip += head + (g_partPct ? " -> terlalu kecil untuk dibagi\n" : " -> tidak disentuh\n");
         continue;
        }
      double part = pr[i] * cl[i] / vol[i];   // perkiraan P/L bagian yang ditutup
      double rest = vol[i] - cl[i];
      lock += part;
      todo++;
      lines += head + " -> tutup " + DoubleToString(cl[i], vd) +
               (rest > 1e-9 ? ", sisa " + DoubleToString(rest, vd) : " (habis)") + " (" + Money(part) + ")\n";
     }
   if(todo == 0)
     {
      MessageBox("Tidak ada yang bisa ditutup dengan PARTIAL " + PartialText() + ":\n\n" + skip +
                 "\nStep lot " + DoubleToString(step, vd) + ", minimal " + DoubleToString(minVol, vd) + ".",
                 "PARTIAL", MB_OK | MB_ICONINFORMATION);
      return;
     }

   string q = "PARTIAL " + PartialText() + (g_partPct ? " dari tiap posisi" : " total, mulai dari posisi paling untung") +
              ":\n\n" + note + lines;
   if(skip != "")
      q += "\n" + skip;
   q += "\nP/L yang dikunci: " + Money(lock) + " (perkiraan).";
   if(Partial_ThenBE)
      q += "\nSetelah itu sisa posisi di-SET BE.";
   q += "\n\nLanjut?";
   if(MessageBox(q, "PARTIAL", MB_YESNO | MB_ICONQUESTION) != IDYES)
     {
      Print("PARTIAL dibatalkan.");
      return;
     }

//--- eksekusi
   int done = 0, failed = 0;
   for(int i = 0; i < n; i++)
     {
      if(cl[i] <= 0)
         continue;
      bool ok = (cl[i] >= vol[i] - 1e-9) ? trade.PositionClose(tk[i]) : trade.PositionClosePartial(tk[i], cl[i]);
      if(ok)
         done++;
      else
        {
         failed++;
         PrintFormat("PARTIAL gagal #%I64u (%s lot): %u %s", tk[i], DoubleToString(cl[i], vd),
                     trade.ResultRetcode(), trade.ResultRetcodeDescription());
        }
     }
   PrintFormat("PARTIAL %s selesai: %d posisi ditutup sebagian, %d gagal.", PartialText(), done, failed);
   if(failed > 0)
      Alert(StringFormat("PARTIAL: %d posisi GAGAL ditutup - cek tab Experts.", failed));
   if(done > 0 && Partial_ThenBE)
      g_pendingBEAt = GetTickCount() + 700;   // tunggu daftar posisi diperbarui, lalu SET BE di OnTimer
  }

// CLOSE ALL TIDAK PERNAH dihalangi rem harian: menutup posisi selalu boleh, yang dikunci hanya entry baru
void CloseAllClicked()
  {
   if(!TradeAllowed())
     {
      Alert("CLOSE ALL butuh tombol Algo Trading menyala + 'Allow Algo Trading' di properti EA.");
      return;
     }

   int    nPos, nOrd;
   double pl;
   CountScope(nPos, nOrd, pl);
   PrintFormat("CLOSE ALL diklik: %d posisi, %d pending.", nPos, nOrd);
   if(nPos == 0 && nOrd == 0)
      return;

   if(CloseAll_Confirm)
     {
      string scope = CloseAll_AllSymbols ? "semua simbol" : _Symbol;
      string q = StringFormat("Tutup %d posisi %s (floating %s)", nPos, scope, Money(pl));
      if(nOrd > 0)
         q += StringFormat(" dan hapus %d pending order", nOrd);
      q += "?";
      if(MessageBox(q, "CLOSE ALL", MB_YESNO | MB_ICONWARNING) != IDYES)
        {
         Print("CLOSE ALL dibatalkan.");
         return;
        }
     }

   int closed = 0, failed = 0;
   for(int pass = 0; pass < 2; pass++)   // 2 putaran: ulangi yang gagal (requote dsb.)
     {
      failed = 0;
      for(int i = PositionsTotal() - 1; i >= 0; i--)
        {
         ulong t = PositionGetTicket(i);
         if(t == 0 || !InScope(PositionGetString(POSITION_SYMBOL)))
            continue;
         if(trade.PositionClose(t))
            closed++;
         else
           {
            failed++;
            PrintFormat("CLOSE ALL gagal tutup #%I64u: %u %s", t,
                        trade.ResultRetcode(), trade.ResultRetcodeDescription());
           }
        }
      if(failed == 0)
         break;
     }

   int deleted = 0;
   if(CloseAll_Pending)
      for(int i = OrdersTotal() - 1; i >= 0; i--)
        {
         ulong t = OrderGetTicket(i);
         if(t == 0 || !InScope(OrderGetString(ORDER_SYMBOL)))
            continue;
         if(trade.OrderDelete(t))
            deleted++;
         else
            PrintFormat("CLOSE ALL gagal hapus order #%I64u: %u %s", t,
                        trade.ResultRetcode(), trade.ResultRetcodeDescription());
        }

   PrintFormat("CLOSE ALL selesai: %d posisi ditutup, %d pending dihapus, %d gagal.", closed, deleted, failed);
   if(failed > 0)
      Alert(StringFormat("CLOSE ALL: %d posisi GAGAL ditutup - cek tab Experts.", failed));
  }

//====================================================================
//  GESER CHART BEBAS (ATAS-BAWAH)
//  MT5 sendiri tetap menggeser kiri-kanan; EA menambah gerak atas-bawah
//  dengan mengunci skala lalu menggeser batas atas & bawahnya.
//====================================================================
// true kalau titik y dekat garis posisi / pending / SL / TP simbol ini
bool NearTradeLevel(const int y)
  {
   double   lv[];
   datetime tm = iTime(_Symbol, _Period, 0);
   for(int i = PositionsTotal() - 1; i >= 0; i--)
     {
      ulong t = PositionGetTicket(i);
      if(t == 0 || PositionGetString(POSITION_SYMBOL) != _Symbol)
         continue;
      int n = ArraySize(lv);
      ArrayResize(lv, n + 3);
      lv[n]     = PositionGetDouble(POSITION_PRICE_OPEN);
      lv[n + 1] = PositionGetDouble(POSITION_SL);
      lv[n + 2] = PositionGetDouble(POSITION_TP);
     }
   for(int i = OrdersTotal() - 1; i >= 0; i--)
     {
      ulong t = OrderGetTicket(i);
      if(t == 0 || OrderGetString(ORDER_SYMBOL) != _Symbol)
         continue;
      int n = ArraySize(lv);
      ArrayResize(lv, n + 3);
      lv[n]     = OrderGetDouble(ORDER_PRICE_OPEN);
      lv[n + 1] = OrderGetDouble(ORDER_SL);
      lv[n + 2] = OrderGetDouble(ORDER_TP);
     }
   for(int i = 0; i < ArraySize(lv); i++)
     {
      if(lv[i] <= 0)
         continue;
      int x = 0, yy = 0;
      if(ChartTimePriceToXY(0, 0, tm, lv[i], x, yy) && MathAbs(yy - y) <= 8)
         return(true);
     }
   return(false);
  }

void HandlePan(const int x, const int y, const string sparam)
  {
   uint flags = (uint)StringToInteger(sparam);
   bool left  = (flags & 1) != 0;
   bool shift = (flags & 4) != 0;
   bool ctrl  = (flags & 8) != 0;

   if(!left)
     {
      g_panActive = false;   // tombol mouse dilepas
      return;
     }

   int h = (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS, 0);
   if(!g_panActive)
     {
      bool keyOK = (PanMode == PAN_FREE) || (PanMode == PAN_SHIFT && shift) || (PanMode == PAN_CTRL && ctrl);
      int  w     = (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS, 0);
      if(!keyOK || x < 0 || x > w || y < 0 || y > h)
         return;
      if(PanMode == PAN_FREE && NearTradeLevel(y))
         return;   // sedang menggeser garis SL/TP/order -> jangan ikut geser chart
      g_panActive = true;
      g_panLastY  = y;
      return;
     }

   int dy = y - g_panLastY;
   if(dy == 0)
      return;
   g_panLastY = y;

   double mx = ChartGetDouble(0, CHART_PRICE_MAX, 0);
   double mn = ChartGetDouble(0, CHART_PRICE_MIN, 0);
   if(h <= 0 || mx <= mn)
      return;
   double shiftP = dy * (mx - mn) / h;   // mouse turun -> isi chart ikut turun
   ChartSetInteger(0, CHART_SCALEFIX, true);
   ChartSetDouble(0, CHART_FIXED_MAX, mx + shiftP);
   ChartSetDouble(0, CHART_FIXED_MIN, mn + shiftP);
   ChartRedraw(0);
  }

//====================================================================
//  EVENT HANDLER
//====================================================================
int OnInit()
  {
   // buang objek EA sisa template (reload UPDATE EA / template chart) supaya urutan gambar benar:
   // latar kartu dibuat lebih dulu, teks di atasnya
   ObjectsDeleteAll(0, PFX);
   trade.LogLevel(LOG_LEVEL_ERRORS);
   trade.SetTypeFillingBySymbol(_Symbol);
   trade.SetDeviationInPoints(CloseAll_Deviation);
   EventSetTimer(1);   // cek order/posisi tiap 1 detik
   if(PanMode != PAN_OFF)
      ChartSetInteger(0, CHART_EVENT_MOUSE_MOVE, true);   // perlu untuk geser chart atas-bawah
   TrailInit();
   AutoBEInit();
   PartialInit();
   HistInit();
   PrintFormat("TPSL_Sound v3.26 aktif untuk %s. Auto BE %s. Trailing stop %s. PARTIAL %s. History %s.", _Symbol,
               g_beOn ? "ON" : "OFF", g_tsOn ? "ON" : "OFF", PartialText(), g_histOn ? "ON" : "OFF");
   ApplyAutoSLTP();
   RecalcToday();
   if(g_histOn)
      RecalcHistory();   // butuh g_dayStart dari RecalcToday
   LoadLock();
   if(ShowNews)
      RefreshNews();
   UpdatePL();
   return(INIT_SUCCEEDED);
  }

void OnDeinit(const int reason)
  {
   EventKillTimer();
   ObjectsDeleteAll(0, PFX);
   if(reason == REASON_REMOVE)   // EA dilepas -> dipasang lagi nanti mulai dari input BE_Enable, TS_Enable, Partial_Default & History_Default
     {
      GlobalVariableDel(TrailGV());
      GlobalVariableDel(AutoBEGV());
      GlobalVariableDel(PartGV());
      GlobalVariableDel(HistGV());
     }
   ChartRedraw(0);
  }

void OnTick()
  {
   ManageBETS();
   UpdatePL();
  }

void OnTimer()
  {
   if(CheckReload())
      return;   // EA sedang dimuat ulang ke versi baru
   if(g_pendingBEAt != 0 && GetTickCount() >= g_pendingBEAt)   // SET BE otomatis setelah PARTIAL
     {
      g_pendingBEAt = 0;
      if(SymbolPositions() > 0)
         SetBE(false);
     }
   if(TimeLocal() - g_beCleanAt >= 60)   // tiap menit: buang tanda BE posisi yang sudah tutup
     {
      g_beCleanAt = TimeLocal();
      CleanBEDone();
     }
   ApplyAutoSLTP();
   ManageBETS();
   if(g_todayDirty || TimeLocal() - g_todayCalcAt >= 5)
      RecalcToday();
   // panel history: hitung ulang hanya saat ada deal baru, ganti hari, atau tiap 10 detik
   if(g_histOn && (g_histDirty || g_histDay != g_dayStart || TimeLocal() - g_histCalcAt >= 10))
      RecalcHistory();
   CheckGuard();
   if(ShowNews && (TimeLocal() - g_newsFetchedAt >= 300 ||
                   (g_newsTime > 0 && TimeTradeServer() - g_newsTime > 300)))
      RefreshNews();
   CheckNewsAlert();
   UpdatePL();
  }

void OnChartEvent(const int id, const long &lparam, const double &dparam, const string &sparam)
  {
   if(id == CHARTEVENT_MOUSE_MOVE && PanMode != PAN_OFF)
     {
      HandlePan((int)lparam, (int)dparam, sparam);
      return;
     }

   if(id == CHARTEVENT_CHART_CHANGE)   // chart di-scroll / zoom / resize
     {
      if(GetTickCount() - g_lastChartUpd >= 30)   // cukup ~30x per detik saat chart digeser
        {
         g_lastChartUpd = GetTickCount();
         UpdatePL();
        }
     }

   if(id == CHARTEVENT_OBJECT_CLICK && sparam == BTN_CLOSE)
     {
      ObjectSetInteger(0, BTN_CLOSE, OBJPROP_STATE, false);   // kembalikan tombol ke posisi tidak tertekan
      ChartRedraw(0);
      CloseAllClicked();
      UpdatePL();
     }

   if(id == CHARTEVENT_OBJECT_CLICK && sparam == BTN_UPDATE)
     {
      ObjectSetInteger(0, BTN_UPDATE, OBJPROP_STATE, false);
      ChartRedraw(0);
      UpdateClicked();
     }

   if(id == CHARTEVENT_OBJECT_CLICK && sparam == BTN_TRAIL)
     {
      ObjectSetInteger(0, BTN_TRAIL, OBJPROP_STATE, false);
      TrailToggle();
      UpdatePL();   // warna & teks tombol langsung berubah
     }

   if(id == CHARTEVENT_OBJECT_CLICK && sparam == BTN_AUTOBE)
     {
      ObjectSetInteger(0, BTN_AUTOBE, OBJPROP_STATE, false);
      AutoBEToggle();
      UpdatePL();   // warna & teks tombol langsung berubah
     }

   if(id == CHARTEVENT_OBJECT_CLICK && sparam == BTN_HIST)
     {
      ObjectSetInteger(0, BTN_HIST, OBJPROP_STATE, false);
      HistToggle();
      UpdatePL();   // panel langsung muncul / hilang, warna tombol ikut
     }

   if(id == CHARTEVENT_OBJECT_CLICK && sparam == BTN_BE)
     {
      ObjectSetInteger(0, BTN_BE, OBJPROP_STATE, false);
      ChartRedraw(0);
      SetBEClicked();
      UpdatePL();
     }

   if(id == CHARTEVENT_OBJECT_CLICK && sparam == BTN_PARTIAL)
     {
      ObjectSetInteger(0, BTN_PARTIAL, OBJPROP_STATE, false);
      ChartRedraw(0);
      PartialClicked();
      UpdatePL();
     }

   if(id == CHARTEVENT_OBJECT_ENDEDIT && sparam == EDIT_PARTIAL)
     {
      PartialEdited();
      UpdatePL();   // tooltip PARTIAL ikut nilai baru
     }
  }

void OnTradeTransaction(const MqlTradeTransaction &trans,
                        const MqlTradeRequest &request,
                        const MqlTradeResult &result)
  {
   if(trans.type == TRADE_TRANSACTION_DEAL_ADD)
     {
      g_todayDirty = true;   // ada deal baru -> P/L hari ini dihitung ulang
      g_histDirty  = true;   // ... begitu juga panel history (di OnTimer berikutnya)
     }

   // TP/SL posisi digeser (perubahan posisi tanpa deal)
   if(trans.type == TRADE_TRANSACTION_POSITION)
     {
      if(SoundOnModify && GetTickCount() > g_selfModUntil)   // perubahan oleh breakeven/trailing EA -> diam
        {
         int d = (int)SymbolInfoInteger(trans.symbol, SYMBOL_DIGITS);
         PrintFormat("%s TP/SL diubah | SL %s | TP %s", trans.symbol,
                     DoubleToString(trans.price_sl, d), DoubleToString(trans.price_tp, d));
         PlaySound(SoundModify);
        }
      return;
     }

   // Selain itu, hanya peduli saat ada deal baru masuk ke history
   if(trans.type != TRADE_TRANSACTION_DEAL_ADD)
      return;

   ulong deal = trans.deal;
   if(deal == 0 || !HistoryDealSelect(deal))
      return;

   // Hanya deal penutupan posisi
   long entry = HistoryDealGetInteger(deal, DEAL_ENTRY);
   if(entry != DEAL_ENTRY_OUT && entry != DEAL_ENTRY_OUT_BY && entry != DEAL_ENTRY_INOUT)
      return;

   // Penyebab penutupan
   long   reason = HistoryDealGetInteger(deal, DEAL_REASON);
   string tag, snd;
   if(reason == DEAL_REASON_TP)      { tag = "TP";       snd = SoundTP; }
   else if(reason == DEAL_REASON_SL) { tag = "SL";       snd = SoundSL; }
   else if(reason == DEAL_REASON_SO) { tag = "STOP OUT"; snd = SoundSL; }
   else
      return;   // ditutup manual / oleh EA -> diam

   string sym    = HistoryDealGetString(deal, DEAL_SYMBOL);
   double vol    = HistoryDealGetDouble(deal, DEAL_VOLUME);
   double price  = HistoryDealGetDouble(deal, DEAL_PRICE);
   double pl     = HistoryDealGetDouble(deal, DEAL_PROFIT)
                 + HistoryDealGetDouble(deal, DEAL_SWAP)
                 + HistoryDealGetDouble(deal, DEAL_COMMISSION);
   int    digits = (int)SymbolInfoInteger(sym, SYMBOL_DIGITS);

   string msg = StringFormat("%s kena %s | %.2f lot @ %s | P/L %.2f %s",
                             sym, tag, vol, DoubleToString(price, digits),
                             pl, AccountInfoString(ACCOUNT_CURRENCY));
   Print(msg);

   // Alert dulu, baru PlaySound -> suara TP/SL kita yang terdengar, bukan alert.wav
   if(ShowAlert)
      Alert(msg);
   PlaySound(snd);

   if(SendPush)
      SendNotification(msg);
  }
//+------------------------------------------------------------------+
