import QtQuick
import Quickshell
import qs.services

// Formatted German date/time, e.g. "Sa. 19. Dez.  21:34".
QtObject {
    property SystemClock clock: SystemClock { precision: Settings.showSeconds ? SystemClock.Seconds : SystemClock.Minutes }
    readonly property string text: {
        const d = clock.date;
        const loc = Qt.locale("de_DE");
        const time = Qt.formatTime(d, Settings.clock24h ? (Settings.showSeconds ? "HH:mm:ss" : "HH:mm") : "h:mm AP");
        return loc.toString(d, "ddd d. MMM") + "   " + time;
    }
}
