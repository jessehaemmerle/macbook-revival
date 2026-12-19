pragma Singleton
import QtQuick

// Revival design tokens. Hosts (shell, greeter, Dateien) set `dark`.
QtObject {
    id: t
    property bool dark: true

    readonly property color accent: "#5B8CFF"
    readonly property color accentHover: "#7AA2FF"
    readonly property color accentText: "#FFFFFF"
    readonly property color danger: dark ? "#FF6B79" : "#C8243A"
    readonly property color success: "#3DD68C"
    readonly property color warning: dark ? "#FFB547" : "#9A5B00"

    // surfaces
    readonly property color bg:        dark ? "#15161B" : "#F3F4F8"
    readonly property color window:    dark ? "#1C1D23" : "#FBFBFD"
    readonly property color sidebar:   dark ? "#202128" : "#EEEFF4"
    readonly property color panel:     dark ? Qt.rgba(0.11, 0.115, 0.14, 0.78) : Qt.rgba(0.98, 0.98, 0.99, 0.74)
    readonly property color panelSolid: dark ? "#23242B" : "#FFFFFF"
    readonly property color raised:    dark ? Qt.rgba(1, 1, 1, 0.07) : Qt.rgba(0, 0, 0, 0.045)
    readonly property color hover:     dark ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(0, 0, 0, 0.07)
    readonly property color pressed:   dark ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(0, 0, 0, 0.12)
    readonly property color border:    dark ? Qt.rgba(1, 1, 1, 0.09) : Qt.rgba(0, 0, 0, 0.09)
    readonly property color selection: Qt.rgba(0.357, 0.549, 1.0, dark ? 0.32 : 0.22)

    // text (all ≥ 4.5:1 on their surfaces)
    readonly property color text:      dark ? "#F2F3F7" : "#16171C"
    readonly property color subtext:   dark ? "#A9ACB8" : "#575B69"
    readonly property color faint:     dark ? "#7C8090" : "#7A7E8C"

    // shape
    readonly property int radiusWindow: 14
    readonly property int radius: 10
    readonly property int radiusSmall: 7
    readonly property int spacing: 8
    readonly property int pad: 12

    // type
    readonly property string font: "Inter"
    readonly property string monoFont: "JetBrainsMono Nerd Font"
    readonly property string iconFont: "Symbols Nerd Font"
    readonly property int fontSize: 13
    readonly property int fontSmall: 11
    readonly property int fontLarge: 16
    readonly property int fontTitle: 22

    // motion (≤ 250 ms)
    readonly property int fast: 120
    readonly property int normal: 200
    readonly property int slow: 250
    readonly property int easing: Easing.OutCubic

    function alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a); }
}
