@echo off
rem Menjalankan worker Shop Analytics Hourly (mode jaga, tanpa batas jam).
rem Dipanggil otomatis saat Windows login (lihat install_autostart.bat), atau bisa diklik manual.
cd /d "%~dp0"
echo.>> worker.log
echo ===== start_worker.bat %date% %time% =====>> worker.log
set "PYTHONIOENCODING=utf-8"
set "PY=py"
if exist "%~dp0.venv\Scripts\python.exe" set "PY=%~dp0.venv\Scripts\python.exe"
"%PY%" -u shop_analytics_hourly.py --stop-hour 0 >> worker.log 2>&1
