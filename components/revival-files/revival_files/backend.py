"""FileBrowser: the QObject the QML UI talks to."""
from __future__ import annotations

import os
import shutil
import subprocess
import threading
from pathlib import Path

from PySide6.QtCore import (Property, QMimeData, QObject, QTimer, QUrl, Signal, Slot)
from PySide6.QtGui import QDesktopServices, QGuiApplication

from . import fsops, places, trash
from .fsops import Entry, mime_for
from .model import FileModel, format_date, icon_for_mime, kind_text

TRASH_URL = "trash:///"


class FileBrowser(QObject):
    pathChanged = Signal()
    historyChanged = Signal()
    placesChanged = Signal()
    statusChanged = Signal()
    busyChanged = Signal()
    showHiddenChanged = Signal()
    viewModeChanged = Signal()
    clipboardChanged = Signal()
    error = Signal(str)
    renameRequested = Signal(int)       # row to start inline rename
    _workDone = Signal(object, str)     # (callback result, error)
    _searchResults = Signal(int, list)

    def __init__(self, start: Path, parent=None):
        super().__init__(parent)
        self.model = FileModel(self)
        self._path = ""
        self._back: list[str] = []
        self._fwd: list[str] = []
        self._hidden = False
        self._view = "grid"
        self._busy = False
        self._busy_text = ""
        self._clip: tuple[str, list[Path]] | None = None
        self._search = ""
        self._search_gen = 0
        self._trash_items: list[trash.TrashItem] = []
        self._volumes: list[places.Place] = []
        self._workDone.connect(self._on_work_done)
        self._searchResults.connect(self._on_search_results)
        self._vol_timer = QTimer(self, interval=3000, timeout=self._refresh_volumes)
        self._vol_timer.start()
        self._refresh_volumes()
        self._owns_clipboard = False
        app = QGuiApplication.instance()
        if app is not None:
            app.aboutToQuit.connect(self._release_clipboard)
        self.navigate(str(start))

    # ---------------- properties
    @Property(str, notify=pathChanged)
    def path(self):
        return self._path

    @Property(str, notify=pathChanged)
    def title(self):
        if self._search:
            return f"Suche: {self._search}"
        if self._path == TRASH_URL:
            return "Papierkorb"
        if self._path == str(Path.home()):
            return "Persönlicher Ordner"
        return Path(self._path).name or "/"

    @Property(bool, notify=pathChanged)
    def inTrash(self):
        return self._path == TRASH_URL

    @Property(bool, notify=pathChanged)
    def searching(self):
        return bool(self._search)

    @Property(list, notify=pathChanged)
    def crumbs(self):
        if self._path == TRASH_URL:
            return [{"label": "Papierkorb", "path": TRASH_URL}]
        p = Path(self._path)
        home = Path.home()
        out = []
        parts = [p] + list(p.parents)
        for q in reversed(parts):
            if q == home:
                out = [{"label": "Persönlicher Ordner", "path": str(q)}]
            elif home in q.parents or q == home or not str(p).startswith(str(home)):
                out.append({"label": q.name or "Computer", "path": str(q)})
        return out

    @Property(bool, notify=historyChanged)
    def canGoBack(self):
        return bool(self._back)

    @Property(bool, notify=historyChanged)
    def canGoForward(self):
        return bool(self._fwd)

    @Property(list, notify=placesChanged)
    def places(self):
        return [{"label": p.label, "path": str(p.path) if p.kind != "trash" else TRASH_URL, "icon": p.icon, "kind": p.kind}
                for p in places.default_places(Path.home())]

    @Property(list, notify=placesChanged)
    def volumes(self):
        return [{"label": v.label, "path": str(v.path), "icon": v.icon, "kind": v.kind} for v in self._volumes]

    @Property(str, notify=statusChanged)
    def status(self):
        if self._busy:
            return self._busy_text
        n = self.model.rowCount()
        sel = self.model.selection()
        txt = f"{n} Objekt" + ("" if n == 1 else "e")
        if sel:
            size = sum(self.model.entry(r).size for r in sel if self.model.entry(r))
            txt += f", {len(sel)} ausgewählt ({fsops.human_size(size)})"
        if self._path != TRASH_URL and os.path.isdir(self._path):
            try:
                free = shutil.disk_usage(self._path).free
                txt += f" – {fsops.human_size(free)} frei"
            except OSError:
                pass
        return txt

    @Property(bool, notify=busyChanged)
    def busy(self):
        return self._busy

    def _get_hidden(self):
        return self._hidden

    def _set_hidden(self, v):
        if v != self._hidden:
            self._hidden = v
            self.showHiddenChanged.emit()
            self.refresh()

    showHidden = Property(bool, _get_hidden, _set_hidden, notify=showHiddenChanged)

    def _get_view(self):
        return self._view

    def _set_view(self, v):
        if v != self._view:
            self._view = v
            self.viewModeChanged.emit()

    viewMode = Property(str, _get_view, _set_view, notify=viewModeChanged)

    @Property(bool, notify=clipboardChanged)
    def canPaste(self):
        return self._clip is not None and not self.inTrash

    # ---------------- navigation
    def _trash_entries(self, query: str = "") -> list[Entry]:
        self._trash_items = trash.list_items([Path(v.path) for v in self._volumes])
        q = query.casefold()
        entries = []
        for it in self._trash_items:
            if q and q not in it.original_path.name.casefold():
                continue
            p = it.trashed_path
            is_dir = p.is_dir() and not p.is_symlink()
            try:
                size = 0 if is_dir else p.lstat().st_size
            except OSError:
                size = 0
            entries.append(Entry(it.original_path.name, p, is_dir, size, it.deleted.timestamp(), mime_for(p.name, is_dir), False, False))
        return entries

    def _selected_trash_items(self) -> list[trash.TrashItem]:
        """Trash items for the selected rows, matched by path – never by row index."""
        by_path = {str(it.trashed_path): it for it in self._trash_items}
        out = []
        for r in self.model.selection():
            e = self.model.entry(r)
            if e and str(e.path) in by_path:
                out.append(by_path[str(e.path)])
        return out

    def _load(self):
        if self._path == TRASH_URL:
            self.model.set_entries(self._trash_entries())
        else:
            try:
                self.model.set_entries(fsops.list_dir(Path(self._path), self._hidden))
            except PermissionError:
                self.model.set_entries([])
                self.error.emit("Keine Berechtigung, diesen Ordner zu öffnen.")
            except FileNotFoundError:
                self.model.set_entries([])
                self.error.emit("Der Ordner existiert nicht mehr.")
        self.statusChanged.emit()

    @Slot(str)
    def navigate(self, path: str):
        self._go(path, record=True)

    def _go(self, path: str, record: bool):
        if path != TRASH_URL:
            path = os.path.abspath(os.path.expanduser(path))
            if not os.path.isdir(path):
                self.error.emit(f"„{path}“ ist kein Ordner.")
                return
        if record and self._path and path != self._path:
            self._back.append(self._path)
            self._fwd.clear()
        self._path = path
        self._search = ""
        self._load()
        self.pathChanged.emit()
        self.historyChanged.emit()

    @Slot()
    def goBack(self):
        if self._back:
            self._fwd.append(self._path)
            self._go(self._back.pop(), record=False)

    @Slot()
    def goForward(self):
        if self._fwd:
            self._back.append(self._path)
            self._go(self._fwd.pop(), record=False)

    @Slot()
    def goUp(self):
        if self._path != TRASH_URL and self._path != "/":
            self.navigate(str(Path(self._path).parent))

    @Slot()
    def refresh(self):
        sel_paths = [str(self.model.entry(r).path) for r in self.model.selection()]
        if self._search:
            self.search(self._search)
            return
        self._load()
        self.model.set_selection({self.model.row_of(p) for p in sel_paths} - {-1})

    def _refresh_volumes(self):
        vols = places.volumes()
        if [v.path for v in vols] != [v.path for v in self._volumes]:
            self._volumes = vols
            self.placesChanged.emit()

    # ---------------- search
    @Slot(str)
    def search(self, query: str):
        query = query.strip()
        self._search_gen += 1
        gen = self._search_gen
        if not query:
            if self._search:
                self._search = ""
                self._load()
                self.pathChanged.emit()
            return
        self._search = query
        self.pathChanged.emit()
        if self._path == TRASH_URL:          # search the trash itself, synchronously
            self.model.set_entries(self._trash_entries(query))
            self.statusChanged.emit()
            return
        root = Path(self._path)
        hidden = self._hidden

        def run():
            found = []
            for p in fsops.search(root, query, limit=300):
                try:
                    st = p.stat()
                    is_dir = p.is_dir()
                    found.append(Entry(p.name, p, is_dir, 0 if is_dir else st.st_size, st.st_mtime, mime_for(p.name, is_dir), p.is_symlink(), False))
                except OSError:
                    continue
            self._searchResults.emit(gen, found)

        threading.Thread(target=run, daemon=True).start()

    def _on_search_results(self, gen, found):
        if gen == self._search_gen and self._search:
            self.model.set_entries(found)
            self.statusChanged.emit()

    # ---------------- selection
    @Slot(int, bool, bool)
    def select(self, row: int, toggle: bool, extend: bool):
        cur = set(self.model.selection())
        if extend and cur:
            anchor = min(cur, key=lambda r: abs(r - row))
            cur |= set(range(min(anchor, row), max(anchor, row) + 1))
        elif toggle:
            cur ^= {row}
        else:
            cur = {row} if row >= 0 else set()
        self.model.set_selection(cur)
        self.statusChanged.emit()

    @Slot()
    def selectAll(self):
        self.model.set_selection(set(range(self.model.rowCount())))
        self.statusChanged.emit()

    @Slot(result=list)
    def selectedRows(self):
        return self.model.selection()

    def _selected_paths(self) -> list[Path]:
        return [self.model.entry(r).path for r in self.model.selection() if self.model.entry(r)]

    # ---------------- open
    @Slot(int)
    def activate(self, row: int):
        e = self.model.entry(row)
        if not e:
            return
        if self.inTrash:
            self.error.emit("Dateien im Papierkorb erst wiederherstellen, um sie zu öffnen.")
            return
        if e.is_dir:
            self.navigate(str(e.path))
        else:
            QDesktopServices.openUrl(QUrl.fromLocalFile(str(e.path)))

    @Slot()
    def openTerminal(self):
        if self._path != TRASH_URL:
            subprocess.Popen(["foot", "--working-directory", self._path], start_new_session=True)

    # ---------------- background work
    def _run(self, text: str, fn, done=None):
        self._busy, self._busy_text = True, text
        self.busyChanged.emit(); self.statusChanged.emit()

        def worker():
            try:
                res = fn()
                self._workDone.emit((done, res), "")
            except Exception as ex:  # noqa: BLE001 – report any failure to the user
                self._workDone.emit((done, None), str(ex))

        threading.Thread(target=worker, daemon=True).start()

    def _on_work_done(self, payload, err):
        done, res = payload
        self._busy = False
        self.busyChanged.emit()
        if err:
            self.error.emit(err)
        self.refresh()
        if done and not err:
            done(res)

    # ---------------- clipboard
    def _set_clip(self, mode: str):
        paths = self._selected_paths()
        if not paths:
            return
        self._clip = (mode, paths)
        md = QMimeData()
        md.setUrls([QUrl.fromLocalFile(str(p)) for p in paths])
        md.setText("\n".join(map(str, paths)))
        verb = "cut" if mode == "cut" else "copy"
        md.setData("x-special/gnome-copied-files", ("\n".join([verb] + [QUrl.fromLocalFile(str(p)).toString() for p in paths])).encode())
        QGuiApplication.clipboard().setMimeData(md)
        self._owns_clipboard = True
        self.clipboardChanged.emit()

    def _release_clipboard(self):
        # PySide6 crashes at exit when the clipboard still holds our QMimeData; on Wayland the
        # selection ends with the app anyway, so releasing it costs nothing.
        if self._owns_clipboard:
            QGuiApplication.clipboard().clear()
            self._owns_clipboard = False

    @Slot()
    def copy(self):
        self._set_clip("copy")

    @Slot()
    def cut(self):
        self._set_clip("cut")

    @Slot()
    def paste(self):
        if self.inTrash:
            return
        mode, paths = self._clip or ("copy", [])
        if not paths:   # files copied in another app
            md = QGuiApplication.clipboard().mimeData()
            paths = [Path(u.toLocalFile()) for u in md.urls() if u.isLocalFile()] if md else []
        if not paths:
            return
        dest = Path(self._path)

        def done(res):
            self.model.set_selection({self.model.row_of(p) for p in res} - {-1})
            self.statusChanged.emit()

        if mode == "cut":
            self._clip = None
            self.clipboardChanged.emit()
            self._run(f"Verschiebe {len(paths)} Objekt(e) …", lambda: fsops.move(paths, dest), done)
        else:
            self._run(f"Kopiere {len(paths)} Objekt(e) …", lambda: fsops.copy(paths, dest), done)

    # ---------------- edit
    @Slot()
    def newFolder(self):
        if self.inTrash:
            return
        try:
            p = fsops.mkdir_unique(Path(self._path))
        except OSError as ex:
            self.error.emit(f"Ordner konnte nicht erstellt werden: {ex.strerror}")
            return
        self._load()
        row = self.model.row_of(p)
        self.model.set_selection({row})
        self.renameRequested.emit(row)

    @Slot(int, str)
    def rename(self, row: int, name: str):
        e = self.model.entry(row)
        if not e or name == e.name:
            return
        try:
            new = fsops.rename(e.path, name)
        except (ValueError, FileExistsError) as ex:
            self.error.emit(str(ex))
            return
        except OSError as ex:
            self.error.emit(f"Umbenennen fehlgeschlagen: {ex.strerror}")
            return
        self._load()
        self.model.set_selection({self.model.row_of(new)})

    @Slot()
    def moveToTrash(self):
        paths = self._selected_paths()
        if not paths:
            return
        if self.inTrash:
            self.deletePermanently()
            return
        self._run("In den Papierkorb …", lambda: [trash.trash(p) for p in paths])

    @Slot()
    def deletePermanently(self):
        if self.inTrash:
            items = self._selected_trash_items()
            self._run("Endgültig löschen …", lambda: [trash.delete_permanently(i) for i in items])

    @Slot()
    def restore(self):
        items = self._selected_trash_items()
        self._run("Wiederherstellen …", lambda: [trash.restore(i) for i in items])

    @Slot()
    def emptyTrash(self):
        vols = [Path(v.path) for v in self._volumes]
        self._run("Papierkorb leeren …", lambda: trash.empty(vols))

    @Slot(str, str)
    def dropFiles(self, urls: str, dest: str):
        """Drag & drop: copy (or move inside the same volume) dropped URLs into dest."""
        urls_ = [QUrl(u.strip()) for u in urls.split("\n") if u.strip()]
        # only real local files: QUrl("https://…").toLocalFile() is "" and Path("") would be the cwd
        paths = [Path(u.toLocalFile()) for u in urls_ if u.isLocalFile() and u.toLocalFile()]
        paths = [p for p in paths if p.is_absolute() and os.path.lexists(p)]
        if not paths or dest == TRASH_URL:
            return
        same_dev = all(os.stat(p).st_dev == os.stat(dest).st_dev for p in paths)
        if same_dev:
            self._run("Verschiebe …", lambda: fsops.move(paths, Path(dest)))
        else:
            self._run("Kopiere …", lambda: fsops.copy(paths, Path(dest)))

    # ---------------- preview / info
    @Slot(int, result="QVariantMap")
    def info(self, row: int):
        e = self.model.entry(row)
        if not e:
            return {}
        d = {"name": e.name, "path": str(e.path), "isDir": e.is_dir, "size": "–" if e.is_dir else fsops.human_size(e.size),
             "modified": format_date(e.mtime), "kind": kind_text(e),
             "icon": "folder" if e.is_dir else icon_for_mime(e.mime), "isImage": e.mime.startswith("image/"),
             "text": "", "items": ""}
        if self.inTrash:
            for it in self._trash_items:
                if it.trashed_path == e.path:
                    d["origin"] = str(it.original_path.parent)
        if e.is_dir:
            try:
                n = sum(1 for _ in os.scandir(e.path))
                d["items"] = f"{n} Objekt" + ("" if n == 1 else "e")
            except OSError:
                d["items"] = ""
        elif (e.mime.startswith("text/") or e.mime in ("application/json", "application/x-shellscript")) and e.size < 2_000_000:
            try:
                with open(e.path, "r", errors="replace") as fh:
                    d["text"] = fh.read(3000)
            except OSError:
                pass
        return d
