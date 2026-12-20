"""Trash following the freedesktop.org Trash specification 1.0."""
from __future__ import annotations

import os
import shutil
from dataclasses import dataclass
from datetime import datetime
from pathlib import Path
from urllib.parse import quote, unquote

from .fsops import unique_name


@dataclass(frozen=True)
class TrashItem:
    trashed_path: Path
    info_path: Path
    original_path: Path
    deleted: datetime


def home_trash() -> Path:
    data = os.environ.get("XDG_DATA_HOME") or os.path.expanduser("~/.local/share")
    return Path(data) / "Trash"


def _device(p: Path) -> int:
    return os.lstat(p).st_dev


def _mount_point(p: Path) -> Path:
    p = Path(os.path.abspath(p))
    dev = _device(p)
    while p != p.parent and _device(p.parent) == dev:
        p = p.parent
    return p


def _trash_for(path: Path) -> tuple[Path, Path | None]:
    """(trash dir, topdir or None for the home trash)."""
    ht = home_trash()
    ht.mkdir(parents=True, exist_ok=True)
    if _device(path) == _device(ht):
        return ht, None
    top = _mount_point(path)
    t = top / f".Trash-{os.getuid()}"
    return t, top


def trash(path: Path) -> TrashItem:
    path = Path(os.path.abspath(path))
    tdir, top = _trash_for(path)
    (tdir / "files").mkdir(parents=True, exist_ok=True, mode=0o700)
    (tdir / "info").mkdir(parents=True, exist_ok=True, mode=0o700)
    # reserve a unique info file atomically
    stem = path.name
    n = 1
    while True:
        name = stem if n == 1 else f"{stem}.{n}"
        info = tdir / "info" / f"{name}.trashinfo"
        try:
            fd = os.open(info, os.O_CREAT | os.O_EXCL | os.O_WRONLY, 0o600)
            break
        except FileExistsError:
            n += 1
    original = str(path.relative_to(top)) if top else str(path)
    now = datetime.now().replace(microsecond=0)
    with os.fdopen(fd, "w") as fh:
        fh.write(f"[Trash Info]\nPath={quote(original)}\nDeletionDate={now.isoformat()}\n")
    target = tdir / "files" / name
    try:
        shutil.move(str(path), str(target))
    except Exception:
        info.unlink(missing_ok=True)
        raise
    return TrashItem(target, info, path, now)


def _read_items(tdir: Path, top: Path | None) -> list[TrashItem]:
    out = []
    info_dir = tdir / "info"
    if not info_dir.is_dir():
        return out
    for info in sorted(info_dir.glob("*.trashinfo")):
        fields = {}
        try:
            for line in info.read_text(errors="replace").splitlines():
                if "=" in line:
                    k, v = line.split("=", 1)
                    fields[k.strip()] = v.strip()
        except OSError:
            continue
        files = tdir / "files" / info.name[: -len(".trashinfo")]
        if "Path" not in fields or not os.path.lexists(files):
            continue
        orig = Path(unquote(fields["Path"]))
        if top and not orig.is_absolute():
            orig = top / orig
        try:
            when = datetime.fromisoformat(fields.get("DeletionDate", ""))
        except ValueError:
            when = datetime.fromtimestamp(info.stat().st_mtime)
        out.append(TrashItem(files, info, orig, when))
    return out


def list_items(extra_topdirs: list[Path] | None = None) -> list[TrashItem]:
    items = _read_items(home_trash(), None)
    for top in extra_topdirs or []:
        items += _read_items(Path(top) / f".Trash-{os.getuid()}", Path(top))
    return sorted(items, key=lambda i: i.deleted, reverse=True)


def restore(item: TrashItem) -> Path:
    item.original_path.parent.mkdir(parents=True, exist_ok=True)
    target = unique_name(item.original_path.parent, item.original_path.name)
    shutil.move(str(item.trashed_path), str(target))
    item.info_path.unlink(missing_ok=True)
    return target


def delete_permanently(item: TrashItem) -> None:
    p = item.trashed_path
    if p.is_dir() and not p.is_symlink():
        shutil.rmtree(p)
    else:
        p.unlink(missing_ok=True)
    item.info_path.unlink(missing_ok=True)


def empty(extra_topdirs: list[Path] | None = None) -> None:
    for item in list_items(extra_topdirs):
        delete_permanently(item)
