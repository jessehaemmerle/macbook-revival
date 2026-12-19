import json

import pytest

import partitions as P

GiB = 1024 ** 3
APFS = "7c3457ef-0000-11aa-aa11-00306543ecac"
ESP = "c12a7328-f81f-11d2-ba4b-00a0c93ec93b"
BASIC = "ebd0a0a2-b9e5-4433-87c0-68b6b72699c7"   # what Disk Utility uses for "MS-DOS (FAT)"
LINUX = "0fc63daf-8483-4772-8e79-3d69d8477de4"


def part(name, size_gib, fstype=None, parttype=BASIC, mounts=(None,), label=None, pk="nvme0n1"):
    return {"name": name, "path": f"/dev/{name}", "type": "part", "size": int(size_gib * GiB),
            "fstype": fstype, "parttype": parttype, "label": label, "partlabel": None,
            "mountpoints": list(mounts), "pkname": pk}


@pytest.mark.parametrize("dev, reason", [
    (part("nvme0n1p2", 200, "apfs", APFS), "macOS"),
    (part("nvme0n1p1", 0.3, "vfat", ESP), "EFI"),
    (part("nvme0n1p3", 60, "ntfs"), "Windows"),
    (part("nvme0n1p3", 60, "BitLocker"), "Windows"),
    (part("nvme0n1p3", 60, "hfsplus", "48465300-0000-11aa-aa11-00306543ecac"), "macOS"),
    (part("nvme0n1p3", 0.6, None, "426f6f74-0000-11aa-aa11-00306543ecac"), "macOS"),
    (part("nvme0n1p3", 0.6, None, "5265636f-7665-11aa-aa11-00306543ecac"), "macOS"),
    (part("nvme0n1p3", 12, "vfat"), "zu klein"),
    (part("nvme0n1p3", 60, "vfat", mounts=["/mnt/x"]), "eingehängt"),
    ({**part("nvme0n1", 250), "type": "disk"}, "ganze"),
    (part("sda2", 60, "vfat", pk="sda"), "Startmedium"),
])
def test_refused(dev, reason):
    ok, why = P.classify_partition(dev, boot_disk="sda")
    assert not ok
    assert reason.lower() in why.lower()


@pytest.mark.parametrize("dev", [
    part("nvme0n1p3", 60, "vfat", label="REVIVAL"),     # created in Disk Utility as MS-DOS (FAT)
    part("nvme0n1p3", 20, "exfat"),
    part("nvme0n1p3", 80, "ext4", LINUX),                # earlier Linux install
    part("nvme0n1p3", 80, None, LINUX),                  # empty partition
])
def test_allowed(dev):
    ok, why = P.classify_partition(dev, boot_disk="sda")
    assert ok, why


def lsblk_doc():
    return {"blockdevices": [
        {"name": "nvme0n1", "path": "/dev/nvme0n1", "type": "disk", "size": 251 * GiB, "fstype": None, "parttype": None,
         "label": None, "partlabel": None, "mountpoints": [None], "pkname": None, "children": [
            part("nvme0n1p1", 0.3, "vfat", ESP, label="EFI"),
            part("nvme0n1p2", 190, "apfs", APFS),
            part("nvme0n1p3", 60, "vfat", label="REVIVAL"),
         ]},
        {"name": "sda", "path": "/dev/sda", "type": "disk", "size": 16 * GiB, "fstype": "iso9660", "parttype": None,
         "label": "REVIVAL_202612", "partlabel": None, "mountpoints": [None], "pkname": None, "children": [
            part("sda1", 2, "iso9660", mounts=["/run/archiso/bootmnt"], pk="sda"),
         ]},
    ]}


def test_candidates_from_lsblk_json():
    cands = P.candidates(lsblk_doc(), boot_disk="sda")
    allowed = [c["path"] for c in cands if c["ok"]]
    assert allowed == ["/dev/nvme0n1p3"]
    refused = {c["path"]: c["reason"] for c in cands if not c["ok"]}
    assert "/dev/nvme0n1p2" in refused and "/dev/sda1" in refused


def test_find_esp_on_same_disk():
    assert P.find_esp(lsblk_doc(), "/dev/nvme0n1p3") == "/dev/nvme0n1p1"
    assert P.find_esp(lsblk_doc(), "/dev/sda1") is None


def test_cli_json(capsys, tmp_path):
    f = tmp_path / "l.json"; f.write_text(json.dumps(lsblk_doc()))
    assert P.main(["candidates", "--lsblk-json", str(f), "--boot-disk", "sda"]) == 0
    out = json.loads(capsys.readouterr().out)
    assert [c["path"] for c in out if c["ok"]] == ["/dev/nvme0n1p3"]
    assert P.main(["esp", "--lsblk-json", str(f), "/dev/nvme0n1p3"]) == 0
    assert capsys.readouterr().out.strip() == "/dev/nvme0n1p1"


def test_human_size():
    assert P.human(60 * GiB) == "60,0 GB"
