"""Qt list model over fsops.Entry / trash items."""
from __future__ import annotations

from datetime import datetime

from PySide6.QtCore import QAbstractListModel, QByteArray, QModelIndex, Qt
from PySide6.QtCore import QMimeDatabase

from .fsops import Entry, human_size

_mimedb = QMimeDatabase()
_icon_cache: dict[str, str] = {}


def icon_for_mime(mime: str) -> str:
    if mime not in _icon_cache:
        mt = _mimedb.mimeTypeForName(mime)
        _icon_cache[mime] = (mt.iconName() if mt.isValid() else "") or "text-x-generic"
    return _icon_cache[mime]


def kind_text(e: Entry) -> str:
    if e.is_dir:
        return "Ordner"
    mt = _mimedb.mimeTypeForName(e.mime)
    return mt.comment() if mt.isValid() and mt.comment() else e.mime


def format_date(ts: float) -> str:
    d = datetime.fromtimestamp(ts)
    today = datetime.now().date()
    if d.date() == today:
        return "Heute, " + d.strftime("%H:%M")
    if (today - d.date()).days == 1:
        return "Gestern, " + d.strftime("%H:%M")
    return d.strftime("%d.%m.%Y, %H:%M")


ROLES = ["name", "path", "isDir", "sizeText", "sizeBytes", "modified", "mime", "iconName", "isImage", "broken", "kindText", "selected"]


class FileModel(QAbstractListModel):
    def __init__(self, parent=None):
        super().__init__(parent)
        self._entries: list[Entry] = []
        self._extra: list[dict] = []        # per-row overrides (trash: original path)
        self._selected: set[int] = set()

    # --- Qt API
    def roleNames(self):
        return {Qt.UserRole + i: QByteArray(r.encode()) for i, r in enumerate(ROLES)}

    def rowCount(self, parent=QModelIndex()):
        return 0 if parent.isValid() else len(self._entries)

    def data(self, index, role=Qt.DisplayRole):
        if not index.isValid() or index.row() >= len(self._entries):
            return None
        e = self._entries[index.row()]
        r = ROLES[role - Qt.UserRole] if role >= Qt.UserRole else "name"
        if r == "name":
            return e.name
        if r == "path":
            return str(e.path)
        if r == "isDir":
            return e.is_dir
        if r == "sizeText":
            return "–" if e.is_dir else human_size(e.size)
        if r == "sizeBytes":
            return e.size
        if r == "modified":
            return format_date(e.mtime)
        if r == "mime":
            return e.mime
        if r == "iconName":
            return "folder" if e.is_dir else ("emblem-symbolic-link" if e.broken else icon_for_mime(e.mime))
        if r == "isImage":
            return e.mime.startswith("image/") and e.size < 40_000_000
        if r == "broken":
            return e.broken
        if r == "kindText":
            return kind_text(e)
        if r == "selected":
            return index.row() in self._selected
        return None

    # --- helpers
    def set_entries(self, entries: list[Entry]):
        self.beginResetModel()
        self._entries = list(entries)
        self._selected.clear()
        self.endResetModel()

    def entry(self, row: int) -> Entry | None:
        return self._entries[row] if 0 <= row < len(self._entries) else None

    def entries(self) -> list[Entry]:
        return self._entries

    def row_of(self, path) -> int:
        for i, e in enumerate(self._entries):
            if str(e.path) == str(path):
                return i
        return -1

    # selection lives in the model so QML delegates can bind to it
    def set_selection(self, rows: set[int]):
        changed = self._selected ^ rows
        self._selected = set(rows)
        role = Qt.UserRole + ROLES.index("selected")
        for r in changed:
            idx = self.index(r)
            self.dataChanged.emit(idx, idx, [role])

    def selection(self) -> list[int]:
        return sorted(self._selected)
