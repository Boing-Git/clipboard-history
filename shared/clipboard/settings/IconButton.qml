import QtQuick

// An M3E icon button, to the token: standard, filled, tonal or outlined; extra small (32) or
// small (40). Round at rest, 8 px corners while pressed; a toggle (`toggle: true`) squares its
// corners (12 px) when selected and takes the selected colours. 8 / 10 % state layer.
Item {
    id: root
    property string icon
    property string variant: "standard"    // standard | filled | tonal | outlined
    property string size: "s"              // xs | s
    property bool toggle: false
    property bool selected: false
    property string tip: ""
    // a standard one on something other than a surface (a snackbar): its own content colour
    property color tint: "transparent"
    signal clicked()

    readonly property bool on: toggle && selected
    readonly property real side: size === "xs" ? 32 : 40
    readonly property color content: tint.a > 0 ? tint : !enabled ? Colors.on_surface
        : variant === "filled" ? (!toggle || on ? Colors.on_primary : Colors.on_surface_variant)
        : variant === "tonal" ? (on ? Colors.on_secondary : Colors.on_secondary_container)
        : variant === "outlined" ? (on ? Colors.inverse_on_surface : Colors.on_surface_variant)
        : (on ? Colors.primary : Colors.on_surface_variant)
    readonly property color container: variant === "filled" ? (!toggle || on ? Colors.primary : Colors.surface_container)
        : variant === "tonal" ? (on ? Colors.secondary : Colors.secondary_container)
        : variant === "outlined" && on ? Colors.inverse_surface
        : "transparent"

    implicitWidth: side
    implicitHeight: side
    activeFocusOnTab: enabled

    Rectangle {
        id: shape
        anchors.fill: parent
        radius: mouse.pressed ? Look.cornerSmall : root.on ? Look.cornerMedium : width / 2
        Behavior on radius { NumberAnimation { duration: Look.spatial.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: Look.spatial.bezier } }
        color: root.container
        opacity: root.enabled ? 1 : 0.1
        Behavior on color { ColorAnimation { duration: Look.effects.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: Look.effects.bezier } }
        border.width: root.variant === "outlined" && !root.on ? 1 : 0
        border.color: Colors.outline_variant
    }
    Rectangle {
        anchors.fill: parent
        radius: shape.radius
        color: root.content
        opacity: !root.enabled ? 0 : mouse.pressed ? Look.pressed : root.activeFocus ? Look.focus : mouse.containsMouse ? Look.hover : 0
        Behavior on opacity { NumberAnimation { duration: Look.effects.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: Look.effects.bezier } }
    }
    Icon {
        anchors.centerIn: parent
        name: root.icon
        size: root.size === "xs" ? 20 : 24
        filled: root.on
        color: root.content
        opacity: root.enabled ? 1 : Look.disabled
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        enabled: root.enabled
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
    Keys.onSpacePressed: root.clicked()
    Keys.onReturnPressed: root.clicked()
    Keys.onEnterPressed: root.clicked()
    FocusRing { corner: shape.radius }
    Accessible.role: Accessible.Button
    Accessible.name: root.tip || root.icon
    Accessible.onPressAction: root.clicked()

    // the plain tooltip, under it after a moment's hover (M3: inverse surface, body small)
    Rectangle {
        visible: root.tip !== "" && mouse.containsMouse && tipDelay.done
        z: 10
        anchors.top: parent.bottom
        anchors.topMargin: 4
        anchors.horizontalCenter: parent.horizontalCenter
        width: tipText.implicitWidth + 16
        height: 24
        radius: Look.cornerExtraSmall
        color: Colors.inverse_surface
        Txt { id: tipText; anchors.centerIn: parent; role: "bodySmall"; text: root.tip; color: Colors.inverse_on_surface }
    }
    Timer {
        id: tipDelay
        property bool done: false
        interval: 500
        running: mouse.containsMouse
        onRunningChanged: if (running) done = false
        onTriggered: done = true
    }
}
