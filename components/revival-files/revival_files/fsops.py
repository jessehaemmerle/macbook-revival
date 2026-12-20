"""File system operations for Dateien. Pure Python, no Qt."""
from __future__ import annotations

import mimetypes
import os
import re
import shutil
import stat
from dataclasses import dataclass
from pathlib import Path
from typing import Iterator

mimetypes.add_type("application/vnd.oasis.opendocument.text", ".odt")
mimetypes.add_type("application/vnd.oasis.opendocument.spreadsheet", ".ods")
mimetypes.add_type("application/vnd.oasis.opendocument.presentation", ".odp")
mimetypes.add_type("text/markdown", ".md")


@dataclass(frozen=True, slots=True)
class Entry:
    name: str
    path: Path
    is_dir: bool
    size: int
    mtime: float
    mime: str
    is_link: bool
    broken: bool


_num = re.compile(r"(\d+)")


def sort_key(name: str):
    """Natural, case-insensitive key: 'Datei 2' < 'Datei 10'."""
    return [(0, int(p), "") if p.isdigit() else (1, 0, p.casefold()) for p in _num.split(name)]


def mime_for(name: str, is_dir: bool) -> str:
    if is_dir:
        return "inode/directory"
    return mimetypes.guess_type(name, strict=False)[0] or "application/octet-stream"


def list_dir(path: Path, show_hidden: bool = False) -> list[Entry]:
    """List a directory: folders first, then natural order. Per-entry errors never raise;
    an unreadable directory raises PermissionError."""
    path = Path(path)
    out: list[Entry] = []
    with os.scandir(path) as it:
        for de in it:
            name = de.name
            if not show_hidden and name.startswith("."):
                continue
            is_link = de.is_symlink()
            broken = False
            try:
                st = de.stat(follow_symlinks=True)
            except OSError:
                broken = True
                try:
                    st = de.stat(follow_symlinks=False)
                except OSError:
                    continue
            is_dir = stat.S_ISDIR(st.st_mode) and not broken
            out.append(Entry(name, path / name, is_dir, 0 if (is_dir or broken) else st.st_size,
                             st.st_mtime, mime_for(name, is_dir), is_link, broken))
    out.sort(key=lambda e: (not e.is_dir, sort_key(e.name)))
    return out


def _split_ext(name: str) -> tuple[str, str]:
    if name.startswith(".") and name.count(".") == 1:
        return name, ""
    stem, dot, ext = name.rpartition(".")
    return (stem, dot + ext) if dot and stem else (name, "")


def unique_name(dest_dir: Path, name: str, copy_suffix: bool = False) -> Path:
    """Free path in dest_dir: 'a.txt', then 'a (Kopie).txt'/'a (Kopie 2).txt' or 'a (2).txt'."""
    target = dest_dir / name
    if not os.path.lexists(target):
        return target
    stem, ext = _split_ext(name)
    n = 1 if copy_suffix else 2
    while True:
        if copy_suffix:
            label = "Kopie" if n == 1 else f"Kopie {n}"
            cand = dest_dir / f"{stem} ({label}){ext}"
        else:
            cand = dest_dir / f"{stem} ({n}){ext}"
        if not os.path.lexists(cand):
            return cand
        n += 1


def _check_not_into_itself(src: Path, dest_dir: Path) -> None:
    s, d = src.resolve(), dest_dir.resolve()
    if d == s or s in d.parents:
        raise ValueError(f"„{src.name}“ kann nicht in sich selbst verschoben oder kopiert werden")


def copy(srcs: list[Path], dest_dir: Path) -> list[Path]:
    out = []
    for src in map(Path, srcs):
        if src.is_dir() and not src.is_symlink():
            _check_not_into_itself(src, dest_dir)
        target = unique_name(dest_dir, src.name, copy_suffix=src.parent.resolve() == Path(dest_dir).resolve())
        if src.is_dir() and not src.is_symlink():
            shutil.copytree(src, target, symlinks=True)
        else:
            shutil.copy2(src, target, follow_symlinks=False)
        out.append(target)
    return out


def move(srcs: list[Path], dest_dir: Path) -> list[Path]:
    out = []
    for src in map(Path, srcs):
        _check_not_into_itself(src, dest_dir)
        if src.parent.resolve() == Path(dest_dir).resolve():
            out.append(src)
            continue
        target = unique_name(dest_dir, src.name)
        shutil.move(str(src), str(target))
        out.append(target)
    return out


def rename(path: Path, new_name: str) -> Path:
    path = Path(path)
    if new_name in ("", ".", "..") or "/" in new_name or "\0" in new_name:
        raise ValueError("Ungültiger Name")
    target = path.parent / new_name
    if target == path:
        return path
    if os.path.lexists(target):
        raise FileExistsError(f"„{new_name}“ existiert bereits")
    path.rename(target)
    return target


def mkdir_unique(parent: Path, base: str = "Neuer Ordner") -> Path:
    n = 1
    while True:
        cand = Path(parent) / (base if n == 1 else f"{base} {n}")
        try:
            cand.mkdir()
            return cand
        except FileExistsError:
            n += 1


def search(root: Path, query: str, limit: int = 500) -> Iterator[Path]:
    """Case-insensitive name search below root, skipping hidden files and folders."""
    q = query.casefold().strip()
    if not q:
        return
    count = 0
    for dirpath, dirnames, filenames in os.walk(root, onerror=lambda e: None):
        dirnames[:] = sorted((d for d in dirnames if not d.startswith(".")), key=sort_key)
        for name in sorted(dirnames + filenames, key=sort_key):
            if name.startswith("."):
                continue
            if q in name.casefold():
                yield Path(dirpath) / name
                count += 1
                if count >= limit:
                    return


def human_size(n: int) -> str:
    if n < 1024:
        return f"{n} Bytes"
    for unit in ("KB", "MB", "GB", "TB"):
        n /= 1024
        if n < 1024 or unit == "TB":
            return f"{n:.1f} {unit}".replace(".", ",")
    return str(n)
