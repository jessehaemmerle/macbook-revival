# Revival OS

**Ein zweites Leben für das MacBook Air 2018 (und andere Macs mit T2-Chip).**

Revival OS ist ein eigenes Betriebssystem auf Linux-Basis mit eigener Oberfläche:
Menüleiste, Dock, Suche, Kontrollzentrum, Anmelde- und Sperrbildschirm, ein eigener
Dateimanager („Dateien“) und eigene Einstellungen – alles im selben Design, hell
oder dunkel. Dazu Firefox und LibreOffice, fertig eingerichtet.

| Desktop & Kontrollzentrum | Suche (⌘ Leertaste) | Dateien |
|---|---|---|
| ![](docs/screenshots/desktop.png) | ![](docs/screenshots/search.png) | ![](docs/screenshots/files.png) |
| **Anmeldung** | **Live-System vom USB-Stick** | **Einstellungen** |
| ![](docs/screenshots/login.png) | ![](docs/screenshots/live.png) | ![](docs/screenshots/settings.png) |

## Was drin ist

- **Oberfläche (eigener Code):** Menüleiste mit WLAN, Ton, Akku und Uhr · Dock mit
  angehefteten und laufenden Apps · Suche für Apps, Dateien und Rechnungen
  (`12*7/2,5` → `33,6`) · Kontrollzentrum (WLAN-Liste mit Passworteingabe, Bluetooth,
  Dunkelmodus, Nicht stören, Helligkeit, Lautstärke, Energiemodus, Musiksteuerung) ·
  Mitteilungen · Lautstärke-/Helligkeitsanzeige · Sperrbildschirm · Anmeldebildschirm ·
  Einstellungen (Hell/Dunkel, Hintergrundbild, Uhr, Systeminfo)
- **Dateien (eigener Dateimanager):** Seitenleiste mit Ordnern und USB-Sticks,
  Pfadleiste, Raster und Liste, Vorschaubilder, Detailspalte mit Textvorschau, Suche,
  Kopieren/Ausschneiden/Einfügen, Umbenennen, Drag & Drop, Papierkorb (auch auf
  USB-Sticks), Tastenkürzel wie am Mac
- **Programme:** Firefox (mit uBlock Origin, Tracking-Schutz) · LibreOffice (Writer,
  Calc, Impress – mit Menüband, öffnet Word/Excel/PowerPoint) · Bildbetrachter ·
  PDF-Betrachter · Video-Player · Texteditor · Rechner · Terminal
- **Mac-Hardware:** T2-Kernel und Treiber von [t2linux](https://t2linux.org) – SSD,
  Tastatur, Trackpad (mit Gesten), WLAN, Bluetooth, Ton, Kamera, Tastaturbeleuchtung,
  Lüftersteuerung

## Installation

### 1. Vorbereiten (in macOS)

1. **Backup machen** (Time Machine). Revival lässt macOS in Ruhe, aber sicher ist sicher.
2. **Platz schaffen:** *Festplattendienstprogramm* → *Partitionieren* → **+** →
   Größe mindestens **20 GB** (empfohlen 60 GB), Format **„MS-DOS (FAT)“**,
   Name **REVIVAL**. Diese Partition wird später für Revival gelöscht.
3. **Booten von USB erlauben:** Mac neu starten, **⌘R** halten → *Dienstprogramme* →
   *Startsicherheitsdienstprogramm* → **„Keine Sicherheit“** und **„Starten von
   externen Medien erlauben“**.
4. macOS **nicht löschen** – die WLAN-Firmware wird beim ersten Start aus macOS übernommen.

### 2. USB-Stick erstellen

ISO von der [Release-Seite](https://github.com/jessehaemmerle/macbook-revival/releases)
laden (sie ist in Teile aufgeteilt, weil GitHub Dateien über 2 GB nicht erlaubt):

```sh
cat revival-os-*.iso.part* > revival-os.iso
shasum -a 256 -c revival-os-*.iso.sha256   # prüfen
```

Dann mit [balenaEtcher](https://etcher.balena.io) auf einen USB-Stick (≥ 8 GB) schreiben.
Am MacBook Air 2018 brauchst du einen USB-C-Stick oder Adapter.

### 3. Ausprobieren und installieren

1. Stick einstecken, Mac einschalten und **⌥ (Option) gedrückt halten** →
   **„EFI Boot“** wählen.
2. Revival startet direkt in den Desktop (Live-System, nichts wird verändert).
   WLAN wird automatisch aus macOS eingerichtet.
3. Im Dock **„Revival installieren“** öffnen und den Schritten folgen. Der Installer
   bietet nur geeignete Partitionen an: macOS, Wiederherstellung, Windows, die
   EFI-Partition und der USB-Stick werden nie verändert. Gestartet wird erst, wenn du
   `INSTALLIEREN` eintippst.
4. Neu starten, **⌥** halten, **„EFI Boot“** wählen. Ohne ⌥ startet weiter macOS.

## Bedienung

Die **⌘-Taste funktioniert wie am Mac**: ⌘C/⌘V/⌘X kopieren und einfügen, ⌘S speichern,
⌘W schließt Tabs/Fenster, ⌘Q beendet – in allen Programmen. Ausnahme Terminal: dort
kopiert ⌘⇧C und fügt ⌘⇧V ein (⌘C bricht wie unter Linux üblich den laufenden Befehl ab).
Zuklappen sperrt den Bildschirm.

| Kürzel | Funktion |
|---|---|
| ⌘ Leertaste | Suche (Apps, Dateien, Rechner) |
| ⌘ Tab | Nächstes Fenster |
| ⌘ ⇧ 3 / ⌘ ⇧ 4 | Bildschirmfoto (ganzer Bildschirm / Bereich) → Bilder/Bildschirmfotos |
| ⌃ ⌘ Q | Bildschirm sperren |
| ⌃ ⌘ F | Vollbild |
| ⌘ ⌥ Esc | Programm sofort beenden |
| ⌘ , | Einstellungen |
| ⌘ ⇧ E | Dateien |
| ⌘ ⌥ T | Terminal |
| ⌃ ← / ⌃ → oder 3 Finger wischen | Arbeitsfläche wechseln |
| F1/F2, F5/F6, F10–F12 | Helligkeit, Tastaturbeleuchtung, Ton |

**Dateien:** ⌘C/⌘X/⌘V, ⌘⌫ in den Papierkorb, ⏎ öffnen, F2 umbenennen, ⌘⇧N neuer
Ordner, ⌘F suchen, ⌘L Pfad eintippen, ⌘1/⌘2 Raster/Liste, ⌘I Detailspalte,
⌘H versteckte Dateien.

## Updates

Revival-Komponenten kommen über eine eigene Paketquelle (GitHub-Releases), das
Basissystem von Arch Linux und der Mac-Kernel von t2linux. Alles zusammen aktualisieren:

```sh
sudo pacman -Syu
```

Die Revival-Pakete werden jede Woche automatisch gegen das aktuelle Arch neu gebaut. Kommt ein
neues Qt, hält pacman das Qt-Update kurz zurück, bis der passende Neubau der Oberfläche bereitsteht –
so stürzt der Desktop nach einem Update nicht ab.

### Sicherheit der Paketquelle

Die Revival-Paketquelle ist **noch nicht signiert** (`SigLevel = Optional TrustAll`, die
t2linux-Quelle ebenso). Wer Release-Dateien dieses GitHub-Repos verändern kann, könnte darüber
Software auf installierte Rechner bringen. Signierte Pakete brauchen einen eigenen
GPG-Schlüssel als GitHub-Secret – siehe offene Punkte im Pull Request.

## Bekannte Grenzen

- **Touch ID** funktioniert nicht zum Anmelden (Linux-Treiber unvollständig).
- **Bluetooth** kann bei gleichzeitigem 2,4-GHz-WLAN stocken – 5-GHz-WLAN nutzen.
- **Ruhezustand** funktioniert, ist aber je nach Gerät nicht so zuverlässig wie unter macOS.
- Das interne **Mikrofon** ist leise (Hardware-Eigenschaft ohne Apples Signalverarbeitung).
- Der **Installer** braucht eine vorher in macOS angelegte Partition; Dual-Boot mit
  Windows (Boot Camp) wird nicht unterstützt.
- Getestet wurde automatisch in einer virtuellen Maschine (Live-Start, komplette
  Installation neben einem macOS-Platzhalter, Neustart, Anmeldung); der Test auf echter
  Hardware – T2-Treiber, WLAN-Firmware aus macOS, Trackpad, Helligkeit – steht noch aus.

## Für Entwickler

```
components/revival-ui/        Design-System (QML-Modul „Revival“: Farben, Symbole, Bedienelemente)
components/revival-shell/     Desktop-Oberfläche (Quickshell/QML)
components/revival-greeter/   Anmeldebildschirm (greetd)
components/revival-files/     Dateien (Python + PySide6 + QML)
components/revival-installer/ Installer (Bash + gum, Sicherheitsregeln in Python)
components/revival-desktop/   Hyprland-Konfiguration, Hilfsprogramme, Voreinstellungen
packages/                     PKGBUILDs (inkl. Quickshell-Neubau gegen aktuelles Qt)
iso/                          archiso-Profil (basiert auf t2linux/archiso-t2)
tools/                        Entwicklungs-Container, Screenshots, Paket- und ISO-Build
```

Alles läuft in einem Arch-Linux-Container:

```sh
tools/dev.sh make test                     # Tests und Konfigurationsprüfung
tools/dev.sh tools/shell-shot.sh shots/x.png "launcher search firefox"   # Screenshot der Oberfläche
tools/dev.sh tools/build-packages.sh       # Pakete → out/repo
tools/dev.sh tools/build-iso.sh            # ISO → out/
tools/boot-test.sh out/revival-os-*.iso    # ISO in QEMU starten, Screenshots
```

GitHub Actions baut für jeden Pull Request, jeden Push auf `main` und wöchentlich Pakete und
ISO und startet die ISO in QEMU. Die Paketquelle wird als Release „repo“ veröffentlicht, bei
Tags `v*` zusätzlich ein Release mit der ISO. `tools/install-test.sh` installiert die ISO in
QEMU auf eine Mac-ähnlich aufgeteilte virtuelle Festplatte und prüft, dass „macOS“ unverändert bleibt.

## Danksagung

[t2linux](https://t2linux.org) (Kernel, Treiber, archiso-t2) ·
[Arch Linux](https://archlinux.org) · [Hyprland](https://hyprland.org) ·
[Quickshell](https://quickshell.org) · [Papirus](https://github.com/PapirusDevelopmentTeam/papirus-icon-theme) ·
[Inter](https://rsms.me/inter/) · [Nerd Fonts](https://www.nerdfonts.com)
