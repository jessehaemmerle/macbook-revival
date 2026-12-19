pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Wayland

// Desktop entries + running windows, joined for the dock and the launcher.
Singleton {
    id: apps
    readonly property var all: DesktopEntries.applications.values
        .filter(e => !e.noDisplay)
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
