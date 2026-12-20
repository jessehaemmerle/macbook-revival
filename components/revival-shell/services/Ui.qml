pragma Singleton
import QtQuick
import Quickshell

// Which shell overlay is open. Only one at a time.
Singleton {
    property string launcherQuery: ""   // set by IPC to prefill the launcher
    property string open: ""          // "", "launcher", "control", "power"
    property bool settingsOpen: false
    property string settingsPage: "appearance"
    function openSettings(page) { settingsPage = page || "appearance"; settingsOpen = true }
    function toggle(name) { open = (open === name) ? "" : name }
    function close() { open = "" }
}
