pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Backlight via brightnessctl (works for the Air's intel_backlight / acpi_video0).
Singleton {
    id: b
    property bool available: false
    property real value: 1.0
    signal changed()

    function set(v) {
        v = Math.max(0.03, Math.min(1, v));
        value = v;
        setter.command = ["brightnessctl", "-q", "set", Math.round(v * 100) + "%"];
        setter.running = true;
        changed();
    }
    function step(d) { if (available) set(value + d) }

    Process {
        id: reader
        command: ["brightnessctl", "-m", "-c", "backlight", "info"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                // name,class,current,percent%,max
                const f = text.trim().split(",");
                if (f.length >= 5) { b.available = true; b.value = parseInt(f[3]) / 100 }
            }
        }
    }
    Process { id: setter }
}
