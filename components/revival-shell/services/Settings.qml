pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// User settings shared by shell and Dateien: ~/.config/revival/settings.json
Singleton {
    id: s
    readonly property string dir: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/revival"
    property alias darkMode: adapter.darkMode
    property alias doNotDisturb: adapter.doNotDisturb
    property alias wallpaper: adapter.wallpaper
    property alias pinned: adapter.pinned
    property alias clock24h: adapter.clock24h
    property alias showSeconds: adapter.showSeconds

    function togglePinned(id) {
        const p = adapter.pinned.slice();
        const i = p.indexOf(id);
        if (i >= 0) p.splice(i, 1); else p.push(id);
        adapter.pinned = p;
    }

    FileView {
        id: file
        path: s.dir + "/settings.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoadFailed: (err) => { Quickshell.execDetached(["mkdir", "-p", s.dir]); writeAdapter() }
        JsonAdapter {
            id: adapter
            property bool darkMode: true
            property bool doNotDisturb: false
            property string wallpaper: "/usr/share/revival/wallpapers/aurora-dark.png"
            property list<string> pinned: ["revival-files", "firefox", "libreoffice-writer", "libreoffice-calc", "org.codeberg.dnkl.foot"]
            property bool clock24h: true
            property bool showSeconds: false
        }
    }
}
