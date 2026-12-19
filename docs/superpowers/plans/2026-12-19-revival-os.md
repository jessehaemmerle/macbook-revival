# Revival OS Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A bootable Arch-based ISO for the MacBook Air 2018 (T2) that starts into a self-built desktop (Quickshell on Hyprland), with an own file manager, themed Firefox and LibreOffice, and an installer that installs next to macOS.

**Architecture:** Own components live in `components/` and are packaged as PKGBUILDs (`packages/`) into a local pacman repo that the archiso profile (`iso/`) installs. The live session auto-logs in to Hyprland which starts `revival-shell`. The installer copies the live root offline onto a partition prepared in macOS. CI builds packages + ISO in an Arch container and boots the ISO in QEMU for a screenshot.

**Tech Stack:** Arch Linux, archiso, linux-t2 (arch-mact2 repo), Hyprland 0.57, Quickshell 0.3 (QML / Qt 6.12), PySide6 6.12 (Python 3), SDDM 0.21, Firefox, LibreOffice fresh, bash + gum, GitHub Actions, QEMU/OVMF.

**Spec:** `docs/superpowers/specs/2026-12-19-revival-os-design.md`

## Global Constraints

- Target: MacBookAir8,1 (T2, no Touch Bar); kernel `linux-t2`, cmdline adds `intel_iommu=on iommu=pt pm_async=off`.
- macOS must never be modified: installer refuses APFS, the Apple recovery partitions and whole disks; it reuses the existing EFI partition only by writing `EFI/BOOT/BOOTX64.EFI` (GRUB `--removable`) and only after explicit confirmation.
- UI language German (de_DE.UTF-8), keyboard layout `de` with Mac variant (`de(mac)`), timezone Europe/Vienna by default (installer lets you change it).
- Font Inter (UI), JetBrains Mono (mono); icon theme Papirus; accent `#5B8CFF`; corner radius 14 (windows/panels), 10 (controls).
- Input → visible reaction < 100 ms; animations ≤ 250 ms.
- All components runnable headless for testing (sway headless + grim) without Hyprland; Hyprland-only features degrade silently.

## Review Focus

1. Installer pointed at the wrong partition (APFS, recovery, whole disk, mounted) → refuses, explains, nothing written. (Task 6 tests `classify_partition`.)
2. File manager on unreadable dirs, broken symlinks, names with newlines/unicode, huge dirs (10k entries) → no crash, listing < 300 ms. (Task 3 tests.)
3. Trash when target is on another filesystem (USB) → uses that volume's `.Trash-$UID`, per freedesktop spec. (Task 3 tests.)
4. Shell without Hyprland/without battery/without network/brightness device (VM, desktop PC) → widgets hide instead of erroring. (Task 2 headless run with zero QML warnings.)
5. Live system without macOS Wi-Fi firmware → shell shows clear hint "WLAN-Firmware fehlt" with action instead of silent empty Wi-Fi list. (Task 2.)

---

### Task 1: Dev container and headless screenshot harness

**Files:** Create `tools/devenv/Dockerfile`, `tools/dev.sh`, `tools/shot.sh`, `Makefile`
- `tools/dev.sh <cmd…>`: runs cmd inside `revival-dev` image (Arch + archiso + all runtime packages), repo mounted at `/src`.
- `tools/shot.sh <out.png> [qs-config-dir]`: starts sway headless (`WLR_BACKENDS=headless WLR_RENDERER=pixman`, output 1440×900 scale 1 — Air 2018 native 2560×1600 @2 = 1280×800 logical; use 1280×800), launches quickshell with the config, waits, grabs `grim`, fails if quickshell logs `WARN`/`ERROR` lines matching `qml`.
- [ ] Build image; `make shot` produces a PNG of an empty sway session. Commit.

### Task 2: revival-shell (Quickshell config)

**Files:** `components/revival-shell/` → `shell.qml`, `theme/Theme.qml` (singleton: colors light/dark, radii, fonts, durations), `bar/TopBar.qml`, `bar/*` widgets (Clock, Battery, Network, Volume, Workspaces), `dock/Dock.qml`, `launcher/Launcher.qml` (+ `launcher/fuzzy.js`), `control/ControlCenter.qml`, `notify/Notifications.qml`, `osd/Osd.qml`, `lock/Lock.qml`, `services/*.qml` (singletons wrapping Pipewire, UPower, NetworkManager via `nmcli`, brightnessctl, Hyprland), `tests/fuzzy.test.mjs`.
- IPC: `qs ipc call launcher toggle`, `controlcenter toggle`, `lock lock`, `osd volume|brightness` — bound in Hyprland.
- `fuzzy.js`: `score(query: string, text: string) -> number` (−1 no match; prefix > word-start > subsequence); `rank(query, entries[]) -> entries[]` top 8. Tests: "fir" ranks Firefox first over "Dateien"; "lo w" matches "LibreOffice Writer"; empty query returns pinned apps; umlauts case-insensitive ("dat" → "Dateien").
- [ ] fuzzy tests (node) fail → implement → pass.
- [ ] Headless screenshot shows bar + dock + launcher open, zero QML warnings. Commit.

### Task 3: revival-files (file manager)

**Files:** `components/revival-files/revival_files/{__init__,__main__,fsops,trash,places,model}.py`, `qml/*.qml`, `tests/test_fsops.py`, `tests/test_trash.py`, `pyproject.toml`.
- `fsops.list_dir(path: Path, show_hidden=False) -> list[Entry]` (`Entry(name, path, is_dir, size, mtime, mime, is_link, broken)`), dirs first, natural sort, case-insensitive; never raises on per-entry errors; raises `PermissionError` for the directory itself.
- `fsops.search(root, query, limit=500) -> Iterator[Path]`; `copy/move(srcs, dest_dir) -> list[Path]` with " (Kopie)" / " (2)" collision naming; `rename`, `mkdir_unique(dir, "Neuer Ordner")`.
- `trash.trash(path) -> Path` per freedesktop Trash spec (home trash or `$topdir/.Trash-$uid`), writes `.trashinfo`; `trash.restore(info)`, `trash.list()`, `trash.empty()`.
- `places.default_places() -> list[Place]` (Home, Schreibtisch, Dokumente, Downloads, Bilder, Musik, Videos, Papierkorb) + mounted removable volumes from `/proc/self/mountinfo` under `/run/media`.
- `model.py`: QAbstractListModel exposing entries; QML UI: sidebar, path bar, grid/list toggle, preview pane (images, text), search field, context menu, keyboard (⌘C/⌘V/⌘⌫/Enter/⌘↑).
- [ ] tests (pytest) incl. Review Focus 2+3 → implement → pass. Headless screenshot of the window. Commit.

### Task 4: Desktop configuration and look

**Files:** `components/revival-desktop/` → `hypr/hyprland.conf`, `hypr/hypridle.conf`, `wallpapers/*.png` (generated from `tools/wallpaper.py`), `sddm/theme/Revival/{Main.qml,theme.conf,metadata.desktop}`, `firefox/policies.json`, `libreoffice/registrymodifications.xcu`, `skel/.config/{gtk-3.0,gtk-4.0}/settings.ini`, `skel/.config/mimeapps.list`, `fontconfig/50-revival.conf`, `os-release`.
- Hyprland: all windows float & centered, rounding 14, blur, gestures (3 fingers horizontal → workspace), keybinds SUPER+Space launcher, SUPER+Q close, SUPER+E Dateien, SUPER+L lock, media/brightness keys → OSD.
- [ ] `hyprland --verify-config` passes; SDDM theme renders in `sddm-greeter-qt6 --test-mode` headless screenshot. Commit.

### Task 5: Packages and local repo

**Files:** `packages/{revival-shell,revival-files,revival-desktop,revival-installer}/PKGBUILD`, `tools/build-packages.sh` → `out/repo/revival.db`.
- `revival-desktop` depends on everything the desktop needs (hyprland, quickshell, sddm, pipewire…, firefox, libreoffice-fresh-de, fonts) so the ISO package list stays short.
- [ ] `tools/dev.sh tools/build-packages.sh` builds all four; `namcap` clean of errors. Commit.

### Task 6: Installer

**Files:** `components/revival-installer/revival-install` (bash + gum), `lib/partitions.py` (`classify_partition(dev_info: dict) -> tuple[bool, str]`), `tests/test_partitions.py`.
- Flow: Begrüßung → Sprache/Zeitzone → Ziel-Partition (only allowed ones) → Name/Benutzer/Passwort → Zusammenfassung + "INSTALLIEREN" tippen → offline copy of `/run/archiso/airootfs` via rsync → chroot config (user, locale, fstab, mkinitcpio, GRUB `--removable` with T2 cmdline, services sddm/NetworkManager/t2fanrd/bluetooth) → firmware copy from live → Fertig.
- [ ] tests for allowed/refused partitions (APFS, Apple_Boot, EFI, mounted, whole disk, too small < 20 GiB) → implement → pass. shellcheck clean. Commit.

### Task 7: ISO profile

**Files:** `iso/` (copied from t2linux/archiso-t2, GPL, credited), `iso/packages.x86_64` (+ revival-desktop, revival-installer, …), `iso/airootfs/etc/…` live user `revival` autologin via SDDM, `iso/profiledef.sh` (name `revival-os`), `tools/build-iso.sh`.
- [ ] `tools/build-iso.sh` → `out/revival-os-*.iso`; boot in QEMU (OVMF, TCG) and screendump shows desktop. Commit.

### Task 8: CI and releases

**Files:** `.github/workflows/build.yml`.
- Jobs: test (pytest, node fuzzy tests, shellcheck, qmllint) → build (privileged Arch container: packages + ISO) → boot-test (QEMU + KVM, screenshot artifact) → release on tag `v*` (ISO + pacman repo files as release assets; repo URL `https://github.com/jessehaemmerle/macbook-revival/releases/latest/download`).
- [ ] Workflow green on the branch. Commit.

### Task 9: README (German)

- Vorbereitung (Backup, Platz in macOS schaffen, Startsicherheit), USB-Stick erstellen, Booten mit ⌥, Live testen, Installieren, Updates, Tastenkürzel, bekannte Grenzen.
