"""Pengaturan per laptop (config.json), dipakai bersama oleh panel dan worker."""
import json
import os
import re
from pathlib import Path

CONFIG_FILE = Path(__file__).resolve().parent / "config.json"
DEFAULT_TAB = "Sheet1"


def parse_sheet_id(text):
    """Terima link Google Sheet atau ID-nya saja. Return "" kalau tidak dikenali."""
    text = (text or "").strip()
    m = re.search(r"/spreadsheets/(?:u/\d+/)?d/([A-Za-z0-9_-]+)", text)
    if m:
        return m.group(1)
    return text if re.fullmatch(r"[A-Za-z0-9_-]{25,}", text) else ""


def sheet_url(sheet_id):
    return f"https://docs.google.com/spreadsheets/d/{sheet_id}/edit"


def load_config():
    try:
        data = json.loads(CONFIG_FILE.read_text(encoding="utf-8-sig"))
    except (OSError, ValueError):
        data = {}
    return {"sheet_id": data.get("sheet_id") or "", "sheet_tab": data.get("sheet_tab") or DEFAULT_TAB}


def save_config(sheet_id, sheet_tab):
    tmp = CONFIG_FILE.with_suffix(".tmp")
    tmp.write_text(json.dumps({"sheet_id": sheet_id, "sheet_tab": sheet_tab}, indent=2), encoding="utf-8")
    os.replace(tmp, CONFIG_FILE)  # worker tidak pernah membaca file setengah jadi
