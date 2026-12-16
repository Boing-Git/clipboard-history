import QtQuick

// An M3 switch, to the token: a 52 × 32 track (2 px outline while off), the handle 16 px off,
// 24 px on and 28 px while held, a 40 px state layer round the handle (8 / 10 %). The handle
// moves and grows on the fast spatial spring, its colours on fast effects.
Item {
    id: root
    property bool checked: false
    signal toggled(bool value)

    implicitWidth: 52
    implicitHeight: 32
    opacity: enabled ? 1 : Look.disabled
    activeFocusOnTab: enabled

    readonly property bool hot: mouse.containsMouse || activeFocus
    readonly property real handle: mouse.pressed ? 28 : checked ? 24 : 16
    readonly property real cx: checked ? width - 16 : 16

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.checked ? Colors.primary : Colors.surface_container_highest
        border.width: root.checked ? 0 : 2
        border.color: Colors.outline
        Behavior on color { ColorAnimation { duration: Look.effects.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: Look.effects.bezier } }
    }
    // the state layer, round the handle
    Rectangle {
        width: 40
        height: 40
        radius: 20
        x: root.cx - 20
        anchors.verticalCenter: parent.verticalCenter
        color: root.checked ? Colors.primary : Colors.on_surface
        opacity: mouse.pressed ? Look.pressed : root.activeFocus ? Look.focus : root.hot ? Look.hover : 0
        Behavior on x { NumberAnimation { duration: Look.spatial.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: Look.spatial.bezier } }
    }
    Rectangle {
        width: root.handle
        height: width
        radius: width / 2
        x: root.cx - width / 2
        anchors.verticalCenter: parent.verticalCenter
        color: root.checked ? (mouse.pressed || root.hot ? Colors.primary_container : Colors.on_primary)
                            : (mouse.pressed || root.hot ? Colors.on_surface_variant : Colors.outline)
        Behavior on x { NumberAnimation { duration: Look.spatial.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: Look.spatial.bezier } }
        Behavior on width { NumberAnimation { duration: Look.spatial.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: Look.spatial.bezier } }
        Behavior on color { ColorAnimation { duration: Look.effects.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: Look.effects.bezier } }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        anchors.margins: -4
        enabled: root.enabled
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled(!root.checked)
    }
    Keys.onSpacePressed: root.toggled(!root.checked)
    Keys.onReturnPressed: root.toggled(!root.checked)
    FocusRing { corner: parent.height / 2 }
    Accessible.role: Accessible.CheckBox
    Accessible.checkable: true
    Accessible.checked: root.checked
    Accessible.onToggleAction: root.toggled(!root.checked)
}
