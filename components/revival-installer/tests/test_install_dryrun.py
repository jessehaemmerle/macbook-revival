"""End-to-end dry run of the installer: every command it would run, no disk touched."""
import json
import os
import subprocess
from pathlib import Path

import test_partitions as T

ROOT = Path(__file__).resolve().parent.parent


def run(tmp_path, **env):
    lsblk = tmp_path / "lsblk.json"
    lsblk.write_text(json.dumps(T.lsblk_doc()))
    log = tmp_path / "cmds.log"
    e = {**os.environ, "REVIVAL_DRY_RUN": "1", "REVIVAL_LOG": str(log), "REVIVAL_LSBLK_JSON": str(lsblk),
         "REVIVAL_INSTALLER_LIB": str(ROOT / "lib"), "REVIVAL_BOOT_DISK": "sda", "REVIVAL_FULLNAME": "Jesse Muster",
         "REVIVAL_USER": "jesse", "REVIVAL_PASSWORD": "geheim", "REVIVAL_HOSTNAME": "macbook-air",
         "REVIVAL_TIMEZONE": "Europe/Vienna", "REVIVAL_CONFIRM": "INSTALLIEREN", **env}
    r = subprocess.run(["bash", str(ROOT / "revival-install")], env=e, capture_output=True, text=True, stdin=subprocess.DEVNULL)
    return r, (log.read_text() if log.exists() else "")


def test_happy_path_formats_only_the_chosen_partition(tmp_path):
    r, cmds = run(tmp_path, REVIVAL_TARGET="/dev/nvme0n1p3")
    assert r.returncode == 0, r.stderr
    assert "mkfs.ext4 -F -q -L RevivalOS /dev/nvme0n1p3" in cmds
    # the FAT partition from Disk Utility keeps its boot-sector signature under ext4 → wipe first,
    # otherwise mount sees two filesystems and refuses (found by tools/install-test.sh in QEMU)
    lines = cmds.splitlines()
    assert lines.index("wipefs -aq /dev/nvme0n1p3") < lines.index("mkfs.ext4 -F -q -L RevivalOS /dev/nvme0n1p3")
    assert "mount -t ext4 /dev/nvme0n1p3 /mnt/revival" in lines
    mkfs = [l for l in cmds.splitlines() if l.startswith("mkfs")]
    assert mkfs == ["mkfs.ext4 -F -q -L RevivalOS /dev/nvme0n1p3"]
    assert "mount /dev/nvme0n1p1 /mnt/revival/boot/efi" in cmds
    assert "grub-install --target=x86_64-efi --efi-directory=/boot/efi --bootloader-id=Revival --removable" in cmds
    assert "intel_iommu=on iommu=pt pm_async=off" in cmds
    assert "useradd -m -G wheel" in cmds and "'jesse'" in cmds
    assert "geheim" not in cmds          # password never logged
    assert "nvme0n1p2" not in cmds       # macOS never touched
    # live-only pieces must not reach the installed system
    for live in ["revival-live-setup.service", "pacman-init.service", "etc-pacman.d-gnupg.mount", "/etc/pacman.d/gnupg/"]:
        assert live in cmds.split("rsync", 1)[1].split("\n", 1)[0], live
    assert "pacman-key --init" in cmds
    # the ISO keeps the kernel under its install_dir ("revival", see iso/profiledef.sh)
    assert "cp /run/archiso/bootmnt/revival/boot/x86_64/vmlinuz-linux-t2" in cmds


def test_refuses_apfs_target_and_writes_nothing(tmp_path):
    r, cmds = run(tmp_path, REVIVAL_TARGET="/dev/nvme0n1p2")
    assert r.returncode != 0
    assert "nicht erlaubt" in r.stderr and "macOS" in r.stderr
    assert cmds == ""


def test_refuses_without_confirmation(tmp_path):
    r, cmds = run(tmp_path, REVIVAL_TARGET="/dev/nvme0n1p3", REVIVAL_CONFIRM="ja")
    assert r.returncode != 0 and "nichts verändert" in r.stderr
    assert cmds == ""


def test_rejects_bad_username(tmp_path):
    r, cmds = run(tmp_path, REVIVAL_TARGET="/dev/nvme0n1p3", REVIVAL_USER="Jesse M")
    assert r.returncode != 0 and cmds == ""


def test_foreign_loader_on_esp_aborts_before_anything_is_formatted(tmp_path):
    esp = tmp_path / "esp"; (esp / "EFI" / "BOOT").mkdir(parents=True)
    (esp / "EFI" / "BOOT" / "BOOTX64.EFI").write_bytes(b"MZ... Windows Boot Manager ...")
    r, cmds = run(tmp_path, REVIVAL_TARGET="/dev/nvme0n1p3", REVIVAL_TEST_ESP_DIR=str(esp))
    assert r.returncode != 0 and "fremder Startlader" in r.stderr
    assert "mkfs" not in cmds


def test_our_own_grub_on_esp_is_fine(tmp_path):
    esp = tmp_path / "esp"; (esp / "EFI" / "BOOT").mkdir(parents=True)
    (esp / "EFI" / "BOOT" / "BOOTX64.EFI").write_bytes(b"MZ ... GRUB ... Revival ...")
    r, cmds = run(tmp_path, REVIVAL_TARGET="/dev/nvme0n1p3", REVIVAL_TEST_ESP_DIR=str(esp))
    assert r.returncode == 0, r.stderr


def test_rejects_full_name_useradd_cannot_store(tmp_path):
    r, cmds = run(tmp_path, REVIVAL_TARGET="/dev/nvme0n1p3", REVIVAL_FULLNAME="Jesse: Muster")
    assert r.returncode != 0 and cmds == ""


def test_rejects_unknown_timezone_path(tmp_path):
    r, cmds = run(tmp_path, REVIVAL_TARGET="/dev/nvme0n1p3", REVIVAL_TIMEZONE="../../bin/sh")
    assert r.returncode != 0 and cmds == ""


def test_target_must_match_exactly(tmp_path):
    r, cmds = run(tmp_path, REVIVAL_TARGET="/dev/nvme0n1p")
    assert r.returncode != 0 and cmds == ""


def test_live_settings_and_installer_do_not_reach_installed_system(tmp_path):
    r, cmds = run(tmp_path, REVIVAL_TARGET="/dev/nvme0n1p3")
    rsync = cmds.split("rsync", 1)[1].split("\n", 1)[0]
    assert "volatile-storage.conf" in rsync and "revival-live.conf" in rsync
    assert "pacman -Rns --noconfirm revival-installer" in cmds
    assert "nofail" in cmds                      # ESP must not block boot
    assert "systemd-inhibit" in cmds             # no suspend while copying
