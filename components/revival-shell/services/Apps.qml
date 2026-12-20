pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Wayland

// Desktop entries + running windows, joined for the dock and the launcher.
Singleton {
    id: apps
    // Helper tools that ship .desktop files but are noise for everyday use.
    readonly property var hidden: ["qv4l2", "qvidcap", "org.codeberg.dnkl.foot-server", "org.codeberg.dnkl.footclient",
        "foot-server", "footclient", "avahi-discover", "bssh", "bvnc", "lstopo", "org.quickshell", "cmake-gui",
        "hyprland-share-picker", "xdg-desktop-portal-gnome", "jconsole-java-openjdk", "jshell-java-openjdk",
        "libreoffice-xsltfilter", "libreoffice-startcenter", "uuctl", "electron", "btop", "htop", "vim", "nvim",
        "org.gnome.Extensions", "assistant", "designer", "linguist", "qdbusviewer", "pavucontrol-qt"]
    readonly property var all: DesktopEntries.applications.values
        .filter(e => !e.noDisplay && hidden.indexOf(e.id) < 0)
        .sort((a, b) => a.name.localeCompare(b.name))

    function byId(id) {
        void apps.all;   // re-evaluate bindings when the entry list (re)loads
        // Windows of the shell itself (settings) report the app id "org.quickshell".
        if (id === "org.quickshell") return DesktopEntries.byId("revival-settings");
        return DesktopEntries.heuristicLookup(id);
    }
    function iconFor(entry) { return entry ? Quickshell.iconPath(entry.icon, "application-x-executable") : Quickshell.iconPath("application-x-executable") }

    function windowsFor(entry) {
        if (!entry) return [];
        const ids = [entry.id.toLowerCase(), (entry.startupClass || "").toLowerCase()];
        return ToplevelManager.toplevels.values.filter(t => {
            const a = (t.appId || "").toLowerCase();
            return a && (ids.indexOf(a) >= 0 || (byId(t.appId) && byId(t.appId).id === entry.id));
        });
    }

    function launchOrFocus(entry) {
        const w = windowsFor(entry);
        if (w.length) w[0].activate(); else entry.execute();
    }
}
