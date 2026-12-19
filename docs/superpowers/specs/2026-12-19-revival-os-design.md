# Revival OS – Design

Stand: 2026-12-19 · Zielgerät: MacBook Air 2018 (MacBookAir8,1, Apple-T2-Chip, kein Touch Bar)

## Absicht

Das MacBook Air von 2018 bekommt ein zweites Leben mit einem eigenen, modernen
Betriebssystem. Es soll sich wie *ein* System anfühlen: eigenes Design, eigener
Desktop, eigener Dateimanager, dazu ein moderner Browser und eine Office-Suite,
alles vorkonfiguriert und im selben Look.

## Ziele

- Bootfähiges Installations-/Live-Abbild (ISO) für USB-Stick, das auf dem T2-Mac
  startet und direkt in den Revival-Desktop führt.
- Hardware des Air 2018 funktioniert: SSD, Tastatur, Trackpad (inkl. Gesten),
  WLAN, Ton, Kamera, Helligkeit, Akku.
- Eigener Desktop: Menüleiste oben, Dock unten, Suche (⌘+Leertaste),
  Kontrollzentrum, Benachrichtigungen, Sperrbildschirm, Lautstärke-/Helligkeits-
  Anzeige, Hell/Dunkel-Modus, eigene Hintergründe, Schrift, Icons, Anmeldebildschirm.
- Eigener Dateimanager im selben Design.
- Browser (Firefox) und Office (LibreOffice) fertig eingerichtet und optisch
  angeglichen.
- Installer, der Revival OS neben macOS installiert.
- Automatischer Build auf GitHub; Updates der eigenen Komponenten per Paketquelle.

## Nicht-Ziele

- Eigener Kernel, eigene Treiber, eigene Browser-Engine, eigenes Office.
- Unterstützung anderer Geräte als T2-Macs (läuft vermutlich auf allen, getestet
  wird nur das Air 2018 bzw. eine VM).
- Touch ID (unter Linux nur eingeschränkt), Sidecar.

## Anti-Ziele (wäre ein Misserfolg, selbst wenn es „läuft“)

- Ein Flickenteppich aus Standard-Linux-Oberflächen, der nicht wie ein System wirkt.
- Ein System, das macOS ungefragt löscht oder den Mac unbootbar macht.
- Ein Desktop, der sich träge anfühlt (Ziel: Eingabe → Reaktion < 100 ms,
  Animationen flüssig auf Intel-UHD-617).

## Rahmenbedingungen

- T2-Macs brauchen den t2linux-Kernel (`linux-t2`) und Pakete aus dem
  `arch-mact2`-Repo; die WLAN-Firmware muss aus macOS kopiert werden
  (`apple-bcm-firmware-fetcher`). macOS bleibt deshalb installiert.
- Vor dem Booten: Startsicherheitsdienstprogramm → „Keine Sicherheit“ und
  „Booten von externen Medien erlauben“.
- Testen ist in dieser Entwicklungsumgebung nur in VM/headless möglich; der Test
  auf echter Hardware passiert beim Nutzer.

## Ansätze (betrachtet)

1. **Bestehenden Desktop (KDE/GNOME) umgestalten** – am schnellsten und robust,
   aber kaum „eigen“; verworfen, weil es dem Kern der Idee widerspricht.
2. **Eigene Oberfläche in Quickshell (QML) auf Hyprland** – eigener Code für
   alles Sichtbare, auf einem ausgereiften Wayland-Compositor mit Unschärfe,
   Animationen und Trackpad-Gesten. **Gewählt.**
3. **Eigener Wayland-Compositor** – maximal eigen, aber Monate an Arbeit für
   etwas, das man am Ende kaum sieht; verworfen.

Vom Nutzer bestätigt: Linux-Basis mit T2-Treibern, eigener Desktop und eigener
Dateimanager, Firefox und LibreOffice angeglichen, Build über GitHub.

## Aufbau (Entscheidungen von Claude, korrigierbar)

| Teil | Umsetzung |
|---|---|
| Basis | Arch Linux + `arch-mact2`-Repo (`linux-t2`, `apple-t2-audio-config`, `t2fanrd`, `apple-bcm-firmware-fetcher`) |
| ISO | `archiso`-Profil, abgeleitet von t2linux/archiso-t2 |
| Compositor | Hyprland, Fenster standardmäßig schwebend (wie macOS), abgerundete Ecken, Unschärfe, 3-Finger-Wischen für Arbeitsflächen |
| Desktop-Shell | `revival-shell`: Quickshell-Konfiguration (QML) – Menüleiste, Dock, Suche, Kontrollzentrum, Benachrichtigungen, OSD, Sperrbildschirm |
| Anmeldung | SDDM mit eigenem QML-Theme im Revival-Design |
| Dateimanager | `revival-files`: Qt 6 / QML mit Python (PySide6); Dateilogik testbar in Python |
| Browser | Firefox + `policies.json` (Startseite, Datenschutz-Voreinstellungen, uBlock Origin) |
| Office | LibreOffice (fresh), Voreinstellungen für Look und Dateiformate |
| Design | gemeinsames Theme-Modul (Farben, Radien, Schrift Inter, Icons), Hell/Dunkel |
| Installer | `revival-install`: geführtes Terminal-Programm, installiert in eine vorher in macOS freigemachte Partition, rührt macOS nicht an |
| Pakete | eigene Komponenten als PKGBUILDs; Paketquelle als GitHub-Release, damit `pacman -Syu` Updates liefert |
| CI | GitHub Actions: Lints/Tests → Pakete bauen → ISO bauen → ISO in QEMU booten und Screenshot ablegen → Release |

## Prüfbar „fertig“

- CI baut die ISO grün; QEMU-Boot zeigt den Revival-Desktop (Screenshot im Artefakt).
- Shell-Komponenten laufen headless und werden per Screenshot geprüft.
- Dateimanager-Logik durch Tests abgedeckt.
- README erklärt Vorbereitung, Booten, Installation und bekannte Grenzen.

## Dem Umsetzenden überlassen

Genaue Farbwerte, Animationen, Icon-Auswahl, Layout-Details innerhalb des
beschriebenen Rahmens.
