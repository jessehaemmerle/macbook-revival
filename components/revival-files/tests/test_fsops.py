import os
import time
from pathlib import Path

import pytest

from revival_files import fsops


def names(entries):
    return [e.name for e in entries]


def test_dirs_first_then_natural_case_insensitive(tmp_path):
    for n in ["b.txt", "Datei 10.txt", "datei 2.txt", "A.txt"]:
        (tmp_path / n).write_text("x")
    for d in ["zOrdner", "Alpha"]:
        (tmp_path / d).mkdir()
    assert names(fsops.list_dir(tmp_path)) == ["Alpha", "zOrdner", "A.txt", "b.txt", "datei 2.txt", "Datei 10.txt"]


def test_hidden_files_only_on_request(tmp_path):
    (tmp_path / ".geheim").write_text("x")
    (tmp_path / "sichtbar").write_text("x")
    assert names(fsops.list_dir(tmp_path)) == ["sichtbar"]
    assert names(fsops.list_dir(tmp_path, show_hidden=True)) == [".geheim", "sichtbar"]


def test_entry_fields(tmp_path):
    f = tmp_path / "bericht.txt"
    f.write_text("hallo")
    (e,) = fsops.list_dir(tmp_path)
    assert e.path == f and not e.is_dir and e.size == 5
    assert abs(e.mtime - f.stat().st_mtime) < 1
    assert e.mime == "text/plain"
    assert not e.is_link and not e.broken


def test_broken_symlink_is_listed_not_raised(tmp_path):
    (tmp_path / "kaputt").symlink_to(tmp_path / "gibtsnicht")
    (e,) = fsops.list_dir(tmp_path)
    assert e.is_link and e.broken and e.size == 0


def test_weird_names(tmp_path):
    for n in ["Zeile\nUmbruch", "Über – Ä ö ß 🎉", "  spaces  "]:
        (tmp_path / n).write_text("x")
    assert sorted(names(fsops.list_dir(tmp_path))) == sorted(["Zeile\nUmbruch", "Über – Ä ö ß 🎉", "  spaces  "])


@pytest.mark.skipif(os.geteuid() == 0, reason="root ignores permissions")
def test_unreadable_directory_raises_permission_error(tmp_path):
    d = tmp_path / "zu"
    d.mkdir()
    d.chmod(0)
    try:
        with pytest.raises(PermissionError):
            fsops.list_dir(d)
    finally:
        d.chmod(0o755)


def test_ten_thousand_entries_fast(tmp_path):
    for i in range(10_000):
        (tmp_path / f"f{i}.dat").touch()
    t = time.perf_counter()
    entries = fsops.list_dir(tmp_path)
    assert len(entries) == 10_000
    assert time.perf_counter() - t < 0.3


def test_copy_into_same_dir_names_copies(tmp_path):
    f = tmp_path / "a.txt"
    f.write_text("1")
    c1 = fsops.copy([f], tmp_path)[0]
    c2 = fsops.copy([f], tmp_path)[0]
    assert c1.name == "a (Kopie).txt" and c2.name == "a (Kopie 2).txt"
    assert c1.read_text() == "1"


def test_copy_directory_recursively_and_collision_in_other_dir(tmp_path):
    src = tmp_path / "src"; (src / "sub").mkdir(parents=True); (src / "sub" / "x").write_text("x")
    dest = tmp_path / "dest"; (dest / "src").mkdir(parents=True)
    out = fsops.copy([src], dest)[0]
    assert out.name == "src (2)" and (out / "sub" / "x").read_text() == "x"


def test_move_and_refuse_into_itself(tmp_path):
    d = tmp_path / "ordner"; d.mkdir()
    f = tmp_path / "f.txt"; f.write_text("x")
    moved = fsops.move([f], d)[0]
    assert moved == d / "f.txt" and not f.exists()
    with pytest.raises(ValueError):
        fsops.move([d], d)


def test_rename(tmp_path):
    f = tmp_path / "alt.txt"; f.write_text("x")
    (tmp_path / "belegt.txt").write_text("y")
    assert fsops.rename(f, "neu.txt") == tmp_path / "neu.txt"
    with pytest.raises(FileExistsError):
        fsops.rename(tmp_path / "neu.txt", "belegt.txt")
    for bad in ["", ".", "..", "a/b"]:
        with pytest.raises(ValueError):
            fsops.rename(tmp_path / "neu.txt", bad)


def test_mkdir_unique(tmp_path):
    assert fsops.mkdir_unique(tmp_path).name == "Neuer Ordner"
    assert fsops.mkdir_unique(tmp_path).name == "Neuer Ordner 2"


def test_search_case_insensitive_skips_hidden(tmp_path):
    (tmp_path / "Docs" / "tief").mkdir(parents=True)
    (tmp_path / "Docs" / "tief" / "Rechnung-Mai.pdf").touch()
    (tmp_path / ".cache").mkdir(); (tmp_path / ".cache" / "rechnung.tmp").touch()
    found = list(fsops.search(tmp_path, "rechnung"))
    assert found == [tmp_path / "Docs" / "tief" / "Rechnung-Mai.pdf"]
    assert len(list(fsops.search(tmp_path, "e", limit=1))) == 1


def test_human_size():
    assert fsops.human_size(0) == "0 Bytes"
    assert fsops.human_size(1536) == "1,5 KB"
    assert fsops.human_size(5 * 1024**3) == "5,0 GB"
