//@ pragma UseQApplication
//@ pragma IconTheme Papirus
import QtQuick
import Quickshell
import Quickshell.Io
import Revival
import qs.services
import "bar"
import "dock"
import "launcher"
import "control"
import "notify"
import "osd"
import "lock"
import "power"
import "polkit"
import "settings"

// Revival OS desktop shell.
ShellRoot {
    Binding { target: Theme; property: "dark"; value: Settings.darkMode }

    Variants { model: Quickshell.screens; Wallpaper {} }
    Variants { model: Quickshell.screens; TopBar {} }
    Variants { model: Quickshell.screens; Dock {} }
    Launcher {}
    ControlCenter {}
    PowerMenu {}
    Notifications {}
    Osd {}
    Lock {}
    SettingsWindow {}
    Idle {}

    // GTK/libadwaita apps and Firefox follow the dark mode through the portal color scheme.
    Connections {
        target: Settings
        function onDarkModeChanged() { Session.applyColorScheme(Settings.darkMode) }
    }
    Component.onCompleted: Session.applyColorScheme(Settings.darkMode)
    LazyLoader { active: Quickshell.env("REVIVAL_NO_POLKIT") !== "1"; PolkitDialog {} }

    // `qs -c revival ipc call <target> <function>`; bound to keys in hyprland.conf
    IpcHandler {
        target: "launcher"
        function toggle(): void { Ui.toggle("launcher") }
        function search(q: string): void { Ui.open = "launcher"; Ui.launcherQuery = q }
    }
    IpcHandler { target: "controlcenter"; function toggle(): void { Ui.toggle("control") } }
    IpcHandler { target: "power"; function toggle(): void { Ui.toggle("power") } }
    IpcHandler { target: "lock"; function lock(): void { Session.lock() } }
    IpcHandler {
        target: "osd"
        function volumeUp(): void { Audio.step(0.05) }
        function volumeDown(): void { Audio.step(-0.05) }
        function mute(): void { Audio.toggleMute() }
        function brightnessUp(): void { Brightness.step(0.06) }
        function brightnessDown(): void { Brightness.step(-0.06) }
    }
    IpcHandler { target: "settings"; function open(page: string): void { Ui.openSettings(page) } }
    IpcHandler { target: "theme"; function toggle(): void { Settings.darkMode = !Settings.darkMode } }
}
