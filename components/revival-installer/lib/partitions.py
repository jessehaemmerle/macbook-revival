#!/usr/bin/env python3
"""Which partitions may Revival OS be installed on? Safety rules for the installer.

Reads `lsblk -J -b -o NAME,PATH,TYPE,SIZE,FSTYPE,PARTTYPE,LABEL,PARTLABEL,MOUNTPOINTS,PKNAME`.
CLI:  partitions.py candidates [--lsblk-json FILE] [--boot-disk sda]   → JSON list
      partitions.py esp [--lsblk-json FILE] /dev/target                 → ESP path on the same disk
"""
from __future__ import annotations

import argparse
import json
import subprocess
import sys

GiB = 1024 ** 3
MIN_SIZE = 20 * GiB

ESP = "c12a7328-f81f-11d2-ba4b-00a0c93ec93b"
APPLE = {
    "7c3457ef-0000-11aa-aa11-00306543ecac": "macOS (APFS)",
    "48465300-0000-11aa-aa11-00306543ecac": "macOS (HFS+)",
    "426f6f74-0000-11aa-aa11-00306543ecac": "macOS-Startpartition",
    "5265636f-7665-11aa-aa11-00306543ecac": "macOS-Wiederherstellung",
    "52637672-7900-11aa-aa11-00306543ecac": "macOS-Wiederherstellung",
    "69646961-6700-11aa-aa11-00306543ecac": "macOS-Startpartition",
}
WINDOWS_FS = {"ntfs", "bitlocker"}
MS_RESERVED = "e3c9e316-0b5c-4db8-817d-f92df00215ae"
WIN_RECOVERY = "de94bba4-06d1-4d40-a16a-bfd50179d6ac"
LSBLK = ["lsblk", "-J", "-b", "-o", "NAME,PATH,TYPE,SIZE,FSTYPE,PARTTYPE,LABEL,PARTLABEL,MOUNTPOINTS,PKNAME"]


def human(n: int) -> str:
    return f"{n / GiB:.1f} GB".replace(".", ",")


def classify_partition(dev: dict, boot_disk: str | None = None) -> tuple[bool, str]:
    """(allowed, explanation). Refuses everything that could hold macOS, Windows, the EFI
    loader or the running live system."""
    ptype = (dev.get("parttype") or "").lower()
    fstype = (dev.get("fstype") or "").lower()
    if dev.get("type") != "part":
        return False, "Das ist eine ganze Festplatte – bitte eine Partition wählen"
    if boot_disk and dev.get("pkname") == boot_disk:
        return False, "Das ist das Startmedium (USB-Stick)"
    if ptype in APPLE or fstype in ("apfs", "hfsplus", "hfs"):
        return False, f"Enthält {APPLE.get(ptype, 'macOS')} – wird nie verändert"
    if ptype == ESP:
        return False, "EFI-Systempartition – wird nur für den Startlader mitbenutzt"
    if fstype in WINDOWS_FS or ptype in (MS_RESERVED, WIN_RECOVERY):
        return False, "Enthält Windows (Boot Camp) – wird nicht verändert"
    if any(m for m in (dev.get("mountpoints") or []) if m):
        return False, "Ist gerade eingehängt – bitte zuerst aushängen"
    if int(dev.get("size") or 0) < MIN_SIZE:
        return False, f"Zu klein ({human(int(dev.get('size') or 0))}, mindestens 20 GB)"
    return True, "Geeignet"


def _walk(devs):
    for d in devs:
        yield d
        yield from _walk(d.get("children") or [])


def candidates(doc: dict, boot_disk: str | None = None) -> list[dict]:
    out = []
    for d in _walk(doc.get("blockdevices", [])):
        if d.get("type") != "part":
            continue
        ok, why = classify_partition(d, boot_disk)
        out.append({"path": d["path"], "size": human(int(d.get("size") or 0)), "label": d.get("label") or d.get("partlabel") or "",
                    "fstype": d.get("fstype") or "leer", "disk": d.get("pkname"), "ok": ok, "reason": why})
    return out


def find_esp(doc: dict, target: str) -> str | None:
    for disk in doc.get("blockdevices", []):
        parts = list(_walk(disk.get("children") or []))
        if any(p.get("path") == target for p in parts):
            for p in parts:
                if (p.get("parttype") or "").lower() == ESP:
                    return p["path"]
    return None


def _load(path: str | None) -> dict:
    if path:
        with open(path) as fh:
            return json.load(fh)
    return json.loads(subprocess.run(LSBLK, check=True, capture_output=True, text=True).stdout)


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("cmd", choices=["candidates", "esp"])
    ap.add_argument("target", nargs="?")
    ap.add_argument("--lsblk-json")
    ap.add_argument("--boot-disk")
    a = ap.parse_args(argv)
    doc = _load(a.lsblk_json)
    if a.cmd == "candidates":
        print(json.dumps(candidates(doc, a.boot_disk), ensure_ascii=False))
        return 0
    esp = find_esp(doc, a.target or "")
    if not esp:
        return 1
    print(esp)
    return 0


if __name__ == "__main__":
    sys.exit(main())
