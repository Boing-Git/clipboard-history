import QtQuick

// what a list page will be while it's still being read: its column, a group title and rows the
// size of real ones (label, help, a control on the right), with their dividers, breathing
// calmly, so the real rows land where these are instead of jumping in after "Reading…"
Item {
    id: sk
    clip: true          // as many rows as fit the room it's given: nothing drawn under what follows
    Column {
        width: Math.min(sk.width, 880)
        x: (sk.width - width) / 2
        SequentialAnimation on opacity {
            loops: Animation.Infinite
            running: sk.visible
            NumberAnimation { from: 1; to: 0.5; duration: 900; easing.type: Easing.InOutSine }
            NumberAnimation { from: 0.5; to: 1; duration: 900; easing.type: Easing.InOutSine }
        }
        // the page's note, then the group's title
        Item { width: parent.width; height: 28; Rectangle { x: 16; y: 4; width: parent.width * 0.6; height: 12; radius: 6; color: Colors.surface_container_high } }
        Item { width: parent.width; height: 40; Rectangle { x: 16; y: 20; width: 96; height: 12; radius: 6; color: Colors.surface_container_highest } }
        Repeater {
            model: 7
            Item {
                id: r
                required property int index
                readonly property bool listRow: true   // the line above the next row (Divider.qml)
                width: parent.width
                height: 72
                Rectangle { x: 16; y: 18; width: 120 + (r.index * 37) % 90; height: 14; radius: 7; color: Colors.surface_container_highest }
                Rectangle { x: 16; y: 42; width: (parent.width - 120) * (0.5 + (r.index * 23) % 40 / 100); height: 12; radius: 6; color: Colors.surface_container_high }
                Rectangle { anchors.right: parent.right; anchors.rightMargin: 16; anchors.verticalCenter: parent.verticalCenter; width: 52; height: 32; radius: 16; color: Colors.surface_container_high }
                Divider {}
            }
        }
    }
}
