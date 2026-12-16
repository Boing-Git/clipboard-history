import QtQuick

// M3's focus indicator: a 3 px ring in secondary, 2 px outside the control and concentric with
// it (its corner + 5), shown while the keyboard is on it (Tab). The control's state layer shows
// focus too, at 10 % (Look.focus).
Rectangle {
    property real corner: 0              // the control's own corner radius
    property bool shown: parent.activeFocus
    anchors.fill: parent
    anchors.margins: -5
    radius: corner + 5
    color: "transparent"
    border.width: 3
    border.color: Colors.secondary
    visible: shown
}
