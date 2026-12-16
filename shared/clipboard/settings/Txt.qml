import QtQuick

// Text in one of M3's type roles (displayLarge … labelSmall), to the scale: size, line height,
// tracking and weight, and the font's optical size to match. `emphasized`: M3E's heavier take.
SmoothText {
    property string role: "bodyMedium"
    property bool emphasized: false
    readonly property var _t: Look.type[role] || Look.type.bodyMedium
    readonly property int _w: emphasized ? _t[4] : _t[3]

    color: Colors.on_surface
    font.pixelSize: _t[0]
    font.letterSpacing: _t[2]
    font.weight: _w
    font.variableAxes: ({ "opsz": _t[0], "wght": _w })
    lineHeight: _t[1]
    lineHeightMode: Text.FixedHeight
    verticalAlignment: Text.AlignVCenter
}
