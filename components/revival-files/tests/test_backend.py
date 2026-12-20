"""Backend behaviour through the same API the QML UI uses (offscreen Qt)."""
import os
import time
from pathlib import Path

import pytest

from PySide6.QtCore import QCoreApplication

from revival_files.backend import TRASH_URL, FileBrowser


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


def test_search_in_trash_never_deletes_other_trashed_items(home):
    """Review finding: searching in the Papierkorb mixed $HOME hits with trash rows."""
    keep = home / "Dokumente" / "keepme.odt"; keep.write_text("K")
    (home / "foo.txt").write_text("F")
    b = FileBrowser(home / "Dokumente")
    b.select(names(b).index("keepme.odt"), False, False)
    b.moveToTrash()
    assert wait(lambda: "keepme.odt" not in names(b))
    b.navigate(TRASH_URL)
    b.search("foo")
    assert wait(lambda: not b.busy)
    QCoreApplication.processEvents()
    # searching the trash only finds trashed items, so nothing outside the trash shows up
    assert names(b) == []
    b.search("keep")
    assert wait(lambda: names(b) == ["keepme.odt"])
    b.select(0, False, False)
    b.restore()
    assert wait(lambda: (home / "Dokumente" / "keepme.odt").exists())
    assert (home / "foo.txt").read_text() == "F"


def test_start_path_accepts_file_uri(home):
    """Review finding: `revival-files %U` gets file:// URIs from xdg-open."""
    from revival_files.__main__ import start_path
    assert start_path(["x", "file://" + str(home / "Dokumente")]) == home / "Dokumente"
    assert start_path(["x", str(home / "Dokumente" / "a.txt")]) == home / "Dokumente"
    assert start_path(["x", "https://example.org"]) == home
    assert start_path(["x"]) == home


def test_dropping_web_links_copies_nothing(home, tmp_path):
    """Review finding: QUrl('https://…').toLocalFile() == '' became Path('.') = cwd."""
    b = FileBrowser(home / "Dokumente")
    before = sorted(names(b))
    b.dropFiles("https://example.org/page\n\nfile://" + str(home / "foo-missing"), str(home / "Dokumente"))
    QCoreApplication.processEvents()
    assert not b.busy and sorted(names(b)) == before
