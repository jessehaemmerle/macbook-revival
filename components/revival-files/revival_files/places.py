"""Sidebar places: standard German user folders and mounted removable volumes."""
from __future__ import annotations

from dataclasses import dataclass
from pathlib import Path


@dataclass(frozen=True)
class Place:
    label: str
    path: Path
    icon: str          # name in Revival Icons
    kind: str = "folder"   # folder | trash | volume


_FOLDERS = [
    ("Schreibtisch", "desktop_mac"),
    ("Dokumente", "file_document_outline"),
    ("Downloads", "download_outline"),
    ("Bilder", "image_outline"),
    ("Musik", "music_note_outline"),
    ("Videos", "filmstrip"),
]


def default_places(home: Path) -> list[Place]:
    home = Path(home)
    out = [Place("Persönlicher Ordner", home, "home_outline")]
    for name, icon in _FOLDERS:
        if (home / name).is_dir():
            out.append(Place(name, home / name, icon))
    out.append(Place("Papierkorb", Path("trash:///"), "trash_can_outline", "trash"))
    return out


def _unescape(s: str) -> str:
    # /proc/self/mountinfo escapes space, tab, newline and backslash as octal
    return (s.replace("\\040", " ").replace("\\011", "\t").replace("\\012", "\n").replace("\\134", "\\"))


def parse_mounts(text: str) -> list[Place]:
    vols = []
    for line in text.splitlines():
        f = line.split(" ")
        if len(f) < 5:
            continue
        mp = _unescape(f[4])
        if mp.startswith("/run/media/") or mp.startswith("/media/"):
            vols.append(Place(Path(mp).name, Path(mp), "usb_flash_drive_outline", "volume"))
    return vols


def volumes() -> list[Place]:
    try:
        return parse_mounts(Path("/proc/self/mountinfo").read_text())
    except OSError:
        return []
