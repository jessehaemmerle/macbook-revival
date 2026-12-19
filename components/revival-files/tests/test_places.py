from pathlib import Path

from revival_files import places


def test_default_places_are_german_and_exist_filter(tmp_path):
    (tmp_path / "Dokumente").mkdir(); (tmp_path / "Downloads").mkdir()
    ps = places.default_places(tmp_path)
    labels = [p.label for p in ps]
    assert labels[0] == "Persönlicher Ordner"
    assert "Dokumente" in labels and "Downloads" in labels
    assert "Musik" not in labels             # missing folders are hidden
    assert labels[-1] == "Papierkorb"


def test_parse_mounts_finds_removable_media():
    text = (
        "22 1 259:2 / / rw,relatime - ext4 /dev/nvme0n1p3 rw\n"
        "40 22 8:1 / /run/media/jesse/MEIN\\040STICK rw,nosuid - vfat /dev/sda1 rw\n"
        "41 22 0:5 / /proc rw - proc proc rw\n"
    )
    vols = places.parse_mounts(text)
    assert [(v.label, str(v.path)) for v in vols] == [("MEIN STICK", "/run/media/jesse/MEIN STICK")]
