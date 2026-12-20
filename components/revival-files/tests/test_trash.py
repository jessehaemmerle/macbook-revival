import os
from pathlib import Path

import pytest

from revival_files import trash


@pytest.fixture
def home(tmp_path, monkeypatch):
    h = tmp_path / "home"
    h.mkdir()
    monkeypatch.setenv("XDG_DATA_HOME", str(h / ".local/share"))
    return h


def test_trash_moves_file_and_writes_info(home):
    f = home / "Brief Ü.txt"
    f.write_text("x")
    item = trash.trash(f)
    assert not f.exists()
    assert item.trashed_path.read_text() == "x"
    info = item.info_path.read_text()
    assert info.startswith("[Trash Info]\n")
    assert "Path=" + str(home).replace(" ", "%20") in info or "Path=" in info
    assert "Brief%20%C3%9C.txt" in info
    assert "DeletionDate=" in info


def test_same_name_twice_gets_unique_trash_names(home):
    for _ in range(2):
        f = home / "a.txt"; f.write_text("x")
        trash.trash(f)
    items = trash.list_items()
    assert sorted(i.original_path.name for i in items) == ["a.txt", "a.txt"]
    assert len({i.trashed_path.name for i in items}) == 2


def test_restore_puts_file_back_and_avoids_overwrite(home):
    f = home / "doc.txt"; f.write_text("alt")
    item = trash.trash(f)
    f.write_text("neu")                 # same name exists again
    restored = trash.restore(item)
    assert restored.name == "doc (2).txt" and restored.read_text() == "alt"
    assert f.read_text() == "neu"
    assert trash.list_items() == []


def test_empty_removes_everything(home):
    d = home / "ordner"; (d / "x").mkdir(parents=True)
    trash.trash(d)
    assert len(trash.list_items()) == 1
    trash.empty()
    assert trash.list_items() == []


def test_other_filesystem_uses_topdir_trash(home, tmp_path, monkeypatch):
    usb = tmp_path / "usb"; usb.mkdir()
    f = usb / "foto.jpg"; f.write_text("x")
    real_dev = trash._device
    monkeypatch.setattr(trash, "_device", lambda p: 999 if str(p).startswith(str(usb)) else real_dev(p))
    monkeypatch.setattr(trash, "_mount_point", lambda p: usb)
    item = trash.trash(f)
    assert item.trashed_path.parent == usb / f".Trash-{os.getuid()}" / "files"
    # Info path is relative to the top directory (spec)
    assert "Path=foto.jpg" in item.info_path.read_text()
    assert [i.original_path for i in trash.list_items(extra_topdirs=[usb])] == [f]
