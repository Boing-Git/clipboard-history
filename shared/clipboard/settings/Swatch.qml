import QtQuick

// the colour a choice will paint, beside its name: one dot per colour role (overlapping when a
// choice paints two), so a colour setting shows what it does before it's picked
Row {
    property var roles: []
    spacing: -6
    Repeater {
        model: parent.roles
        Rectangle {
            required property var modelData
            width: 20
            height: 20
            radius: 10
            color: Colors[modelData]
            // its edge: a dark role on a dark menu would otherwise vanish
            border.width: 1
            border.color: Colors.outline
        }
    }
}
