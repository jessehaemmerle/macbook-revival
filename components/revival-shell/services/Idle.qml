import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.UPower

// Idle handling: dim after 4 min, lock after 5 min, suspend after 15 min on battery.
// Video players and browsers playing video inhibit idle (respectInhibitors).
Scope {
    property real savedBrightness: -1

    IdleMonitor {
        timeout: 240
        respectInhibitors: true
        onIsIdleChanged: {
            if (isIdle && Brightness.available) { savedBrightness = Brightness.value; Brightness.set(Math.min(Brightness.value, 0.25)) }
            else if (!isIdle && savedBrightness >= 0) { Brightness.set(savedBrightness); savedBrightness = -1 }
        }
    }
    IdleMonitor {
        timeout: 300
        respectInhibitors: true
        onIsIdleChanged: if (isIdle && !Session.live) Session.lock()
    }
    IdleMonitor {
        timeout: 900
        respectInhibitors: true
        onIsIdleChanged: if (isIdle && UPower.onBattery) Session.suspend()
    }
}
