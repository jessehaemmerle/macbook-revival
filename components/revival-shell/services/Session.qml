pragma Singleton
import QtQuick
import Quickshell

Singleton {
    readonly property bool hyprland: (Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") || "") !== ""
    readonly property string user: Quickshell.env("USER") || Quickshell.env("LOGNAME") || "benutzer"
    readonly property bool live: user === "revival-live"
    signal lockRequested()

    function lock() { lockRequested() }
    function logout() { Quickshell.execDetached(hyprland ? ["hyprctl", "dispatch", "exit"] : ["loginctl", "terminate-session", "self"]) }
    function suspend() { lock(); Quickshell.execDetached(["systemctl", "suspend"]) }
    function reboot() { Quickshell.execDetached(["systemctl", "reboot"]) }
    function poweroff() { Quickshell.execDetached(["systemctl", "poweroff"]) }
    function applyColorScheme(dark) {
        Quickshell.execDetached(["gsettings", "set", "org.gnome.desktop.interface", "color-scheme", dark ? "prefer-dark" : "default"]);
        Quickshell.execDetached(["gsettings", "set", "org.gnome.desktop.interface", "gtk-theme", dark ? "Adwaita-dark" : "Adwaita"]);
    }
    function run(cmd) { Quickshell.execDetached(["sh", "-c", cmd]) }
}
