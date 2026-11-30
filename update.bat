@echo off
setlocal EnableExtensions
rem ================================================================
rem  update.bat - tarik versi terbaru EA dari GitHub lalu compile.
rem  Repo ini harus ada di: <Data Folder MT5>\MQL5\Experts\tuai-mt5-ea
rem  Setelah compile sukses, MT5 otomatis memuat ulang EA yang sedang
rem  menempel di chart (input yang sudah diatur tetap).
rem ================================================================
cd /d "%~dp0"

where git >nul 2>nul
if errorlevel 1 (
  echo Git belum terpasang. Install "Git for Windows" dulu: https://git-scm.com/download/win
  pause
  exit /b 1
)

echo [1/2] git pull ...
git pull --ff-only
if errorlevel 1 (
  echo.
  echo GAGAL git pull. Cek koneksi internet, atau ada file yang diubah lokal di folder ini.
  pause
  exit /b 1
)

rem PENTING: bagian di ATAS baris ini jangan diubah. git pull bisa menimpa update.bat yang
rem sedang berjalan, dan cmd melanjutkan membaca dari posisi byte yang sama di file baru.

rem Folder data MT5 = tiga tingkat di atas folder ini (...\MQL5\Experts\tuai-mt5-ea)
pushd "%~dp0..\..\.."
set "DATA=%CD%"
popd

rem Lokasi instalasi MT5 tercatat di origin.txt di folder data.
rem Instalasi portable tidak punya origin.txt: folder data = folder instalasi.
set "MT5DIR="
if exist "%DATA%\origin.txt" (
  for /f "usebackq delims=" %%i in (`type "%DATA%\origin.txt"`) do set "MT5DIR=%%i"
)
if not defined MT5DIR set "MT5DIR=%DATA%"
set "ME=%MT5DIR%\metaeditor64.exe"
if not exist "%ME%" (
  echo.
  echo metaeditor64.exe tidak ditemukan di "%MT5DIR%".
  echo Compile manual: buka file .mq5 di MetaEditor lalu tekan F7.
  pause
  exit /b 1
)

echo [2/2] compile ...
set "FAIL=0"
for %%f in ("%~dp0*.mq5") do (
  echo.
  echo --- %%~nxf
  "%ME%" /compile:"%%~ff" /inc:"%DATA%\MQL5" /log:"%%~dpnf.log"
  type "%%~dpnf.log"
  type "%%~dpnf.log" | findstr /i /r /c:"result:* 0 error" >nul
  if errorlevel 1 set /a FAIL+=1
)

echo.
if %FAIL% gtr 0 (
  echo Ada %FAIL% file yang GAGAL compile - EA di chart tetap versi lama. Cek log di atas.
  pause
  exit /b 1
)
rem Compile dari command line TIDAK membuat MT5 memuat ulang EA yang sedang jalan.
rem Taruh file tanda di MQL5\Files; EA (v2.80+) melihatnya lalu memuat ulang dirinya lewat template chart.
if not exist "%DATA%\MQL5\Files" mkdir "%DATA%\MQL5\Files"
echo %date% %time%> "%DATA%\MQL5\Files\tuai-mt5-ea.reload"
echo Selesai. EA di chart dimuat ulang otomatis dalam 1-2 detik.
pause
