import QtQuick

// M3E's connected button group, to the spec: one choice of a few, as tonal toggle buttons
// joined 2 px apart (40 px, label large, 16 px in). Unpicked: secondary container, full corners
// where the group ends and 8 px inner corners (4 px while pressed). Picked: secondary, its text
// on-secondary, fully round. Shapes morph on the fast spatial spring, colours on fast effects.
//   model: [{ id, label, icon? }]   current: the picked id
Item {
    id: group
    property var model: []
    property string current: ""
    property bool mono: false
    signal picked(string id)

    implicitHeight: 40
    implicitWidth: row.implicitWidth

    Row {
        id: row
        height: parent.height
        spacing: 2
        Repeater {
            model: group.model
            Item {
                id: b
                required property var modelData
                required property int index
                readonly property bool on: group.current === modelData.id
                readonly property bool first: index === 0
                readonly property bool last: index === group.model.length - 1
                readonly property real full: height / 2
                readonly property real inner: hit.pressed ? 4 : 8
                // round all over when picked; otherwise only where the group ends
                readonly property real rStart: on || first ? full : inner
                readonly property real rEnd: on || last ? full : inner
                readonly property color ink: on ? Colors.on_secondary : Colors.on_secondary_container
                height: group.height
                width: Math.max(58, content.implicitWidth + 32)
                activeFocusOnTab: visible
                Keys.onReturnPressed: group.picked(b.modelData.id)
                Keys.onEnterPressed: group.picked(b.modelData.id)
                Keys.onSpacePressed: group.picked(b.modelData.id)
                Accessible.role: Accessible.RadioButton
                Accessible.name: b.modelData.label
                Accessible.onPressAction: group.picked(b.modelData.id)
                Accessible.checkable: true
                Accessible.checked: b.on
                FocusRing { corner: b.on ? b.full : b.inner }

                Rectangle {
                    id: shape
                    anchors.fill: parent
                    color: b.on ? Colors.secondary : Colors.secondary_container
                    topLeftRadius: b.rStart
                    bottomLeftRadius: b.rStart
                    topRightRadius: b.rEnd
                    bottomRightRadius: b.rEnd
                    Behavior on color { ColorAnimation { duration: Look.effects.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: Look.effects.bezier } }
                    Behavior on topLeftRadius { NumberAnimation { duration: Look.spatial.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: Look.spatial.bezier } }
                    Behavior on bottomLeftRadius { NumberAnimation { duration: Look.spatial.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: Look.spatial.bezier } }
                    Behavior on topRightRadius { NumberAnimation { duration: Look.spatial.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: Look.spatial.bezier } }
                    Behavior on bottomRightRadius { NumberAnimation { duration: Look.spatial.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: Look.spatial.bezier } }
                }
                Rectangle {
                    anchors.fill: parent
                    color: b.ink
                    opacity: hit.pressed ? Look.pressed : b.activeFocus ? Look.focus : hit.containsMouse ? Look.hover : 0
                    topLeftRadius: shape.topLeftRadius
                    bottomLeftRadius: shape.bottomLeftRadius
                    topRightRadius: shape.topRightRadius
                    bottomRightRadius: shape.bottomRightRadius
                }
                Row {
                    id: content
                    anchors.centerIn: parent
                    spacing: 8
                    Icon {
                        visible: !!b.modelData.icon
                        anchors.verticalCenter: parent.verticalCenter
                        name: b.modelData.icon || ""
                        size: 20
                        filled: b.on
                        color: b.ink
                    }
                    Txt {
                        anchors.verticalCenter: parent.verticalCenter
                        role: "labelLarge"
                        text: b.modelData.label
                        color: b.ink
                        font.family: group.mono ? Look.mono : Look.font
                    }
                }
                MouseArea {
                    id: hit
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: group.picked(b.modelData.id)
                }
            }
        }
    }
}
