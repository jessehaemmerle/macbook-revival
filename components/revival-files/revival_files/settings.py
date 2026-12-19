"""Reads the shared ~/.config/revival/settings.json (written by the shell)."""
from __future__ import annotations

import json
import os
from pathlib import Path

from PySide6.QtCore import QFileSystemWatcher, QObject, Property, Signal


def settings_path() -> Path:
    base = os.environ.get("XDG_CONFIG_HOME") or os.path.expanduser("~/.config")
    return Path(base) / "revival" / "settings.json"


class SharedSettings(QObject):
    darkModeChanged = Signal()

    def __init__(self, parent=None):
        super().__init__(parent)
        self._dark = True
        self._path = settings_path()
        self._watcher = QFileSystemWatcher(self)
        self._watcher.fileChanged.connect(self._load)
        self._watcher.directoryChanged.connect(self._load)
        self._load()

    def _load(self, *_):
        try:
            data = json.loads(self._path.read_text())
            dark = bool(data.get("darkMode", True))
        except (OSError, ValueError):
            dark = True
        for p in (str(self._path), str(self._path.parent)):
            if os.path.exists(p) and p not in self._watcher.files() + self._watcher.directories():
                self._watcher.addPath(p)
        if dark != self._dark:
            self._dark = dark
            self.darkModeChanged.emit()

    @Property(bool, notify=darkModeChanged)
    def darkMode(self):
        return self._dark
