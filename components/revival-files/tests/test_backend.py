"""Backend behaviour through the same API the QML UI uses (offscreen Qt)."""
import os
import time
from pathlib import Path

import pytest

os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
from PySide6.QtCore import QCoreApplication  # noqa: E402
from PySide6.QtGui import QGuiApplication  # noqa: E402

from revival_files.backend import TRASH_URL, FileBrowser  # noqa: E402

app = QGuiApplication.instance() or QGuiApplication([])


def wait(cond, timeout=5.0):
    end = time.time() + timeout
    while time.time() < end:
        QCoreApplication.processEvents()
        if cond():
            return True
        time.sleep(0.01)
    return False


@pytest.fixture
def home(tmp_path, monkeypatch):
    monkeypatch.setenv("HOME", str(tmp_path))
    monkeypatch.setenv("XDG_DATA_HOME", str(tmp_path / ".local/share"))
    (tmp_path / "Dokumente").mkdir()
    (tmp_path / "Dokumente" / "a.txt").write_text("A")
    return tmp_path


def names(b):
    return [b.model.entry(i).name for i in range(b.model.rowCount())]


def test_navigation_history_and_crumbs(home):
    b = FileBrowser(home)
    assert b.title == "Persönlicher Ordner"
    b.navigate(str(home / "Dokumente"))
    assert names(b) == ["a.txt"]
    assert [c["label"] for c in b.crumbs] == ["Persönlicher Ordner", "Dokumente"]
    b.goBack(); assert b.path == str(home) and b.canGoForward
    b.goForward(); assert b.path == str(home / "Dokumente")
    b.goUp(); assert b.path == str(home)


def test_new_folder_rename_copy_paste(home):
    b = FileBrowser(home / "Dokumente")
    b.newFolder()
    assert "Neuer Ordner" in names(b)
    b.rename(names(b).index("Neuer Ordner"), "Projekte")
    assert names(b)[0] == "Projekte"
    b.select(names(b).index("a.txt"), False, False)
    b.copy(); b.paste()
    assert wait(lambda: "a (Kopie).txt" in names(b))
    assert not b.busy


def test_trash_and_restore_roundtrip(home):
    b = FileBrowser(home / "Dokumente")
    b.select(names(b).index("a.txt"), False, False)
    b.moveToTrash()
    assert wait(lambda: names(b) == [])
    b.navigate(TRASH_URL)
    assert b.inTrash and names(b) == ["a.txt"]
    b.select(0, False, False)
    b.restore()
    assert wait(lambda: names(b) == [])
    assert (home / "Dokumente" / "a.txt").read_text() == "A"


def test_search_finds_nested_and_clears(home):
    (home / "Dokumente" / "tief").mkdir()
    (home / "Dokumente" / "tief" / "Rechnung.pdf").write_text("x")
    b = FileBrowser(home)
    b.search("rechnung")
    assert wait(lambda: names(b) == ["Rechnung.pdf"])
    assert b.searching
    b.search("")
    assert not b.searching and "Dokumente" in names(b)


def test_errors_are_reported_not_raised(home):
    b = FileBrowser(home)
    got = []
    b.error.connect(got.append)
    b.navigate(str(home / "gibt-es-nicht"))
    assert got and b.path == str(home)
    b.rename(0, "a/b")
    assert len(got) == 2
