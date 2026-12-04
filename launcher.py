"""Buka aplikasi: jalankan panel Streamlit di latar belakang (kalau belum jalan), lalu buka browser.
Dipakai oleh shortcut desktop hasil installer."""
import subprocess
import sys
import time
import urllib.request
import webbrowser
from pathlib import Path

HERE = Path(__file__).resolve().parent
PORT = 8765
URL = f"http://localhost:{PORT}"
LOG = HERE / "app.log"


def alive():
    try:
        with urllib.request.urlopen(URL + "/_stcore/health", timeout=2):
            return True
    except Exception:
        return False


def start_panel():
    python = Path(sys.executable).with_name("python.exe")  # shortcut memakai pythonw.exe
    with open(LOG, "w", encoding="utf-8") as log:
        subprocess.Popen(
            [str(python), "-m", "streamlit", "run", str(HERE / "shop_analytics_app.py"),
             "--server.port", str(PORT),
             "--server.address", "localhost",  # panel tidak bisa diakses dari laptop lain
             "--server.headless", "true",      # tanpa pertanyaan email di konsol tersembunyi
             "--browser.gatherUsageStats", "false"],
            cwd=HERE, stdout=log, stderr=subprocess.STDOUT,
            creationflags=0x08000000 | 0x00000200)  # tanpa jendela, tetap jalan setelah launcher selesai


def main():
    if not alive():
        start_panel()
        for _ in range(60):
            if alive():
                break
            time.sleep(1)
    if alive():
        webbrowser.open(URL)
    else:
        import ctypes
        ctypes.windll.user32.MessageBoxW(0, f"Aplikasi gagal dibuka. Lihat file:\n{LOG}",
                                         "Shop Analytics Tracker", 0x10)


if __name__ == "__main__":
    main()
