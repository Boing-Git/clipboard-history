import QtQuick

// An M3E button, to the token: filled, tonal, outlined or text; extra small (32), small (40) or
// medium (56). Round at rest; pressed, its corners morph in (8 px, 12 px at medium) on the fast
// spatial spring, M3E's press instead of a shrink. Hover and press lay the content colour over it
// (8 / 10 %). Disabled: the container at 10 % (12 % tonal) and the content at 38 % of on-surface.
Item {
    id: root
    property string text
    property string icon
    property string variant: "filled"      // filled | tonal | outlined | text
    property string size: "s"              // xs | s | m
    signal clicked()

    readonly property var spec: size === "xs" ? { h: 32, pad: 12, icon: 20, gap: 4, pressedR: Look.cornerSmall, role: "labelLarge" }
        : size === "m" ? { h: 56, pad: 24, icon: 24, gap: 8, pressedR: Look.cornerMedium, role: "titleMedium" }
        : { h: 40, pad: 16, icon: 20, gap: 8, pressedR: Look.cornerSmall, role: "labelLarge" }
    readonly property color content: !enabled ? Colors.on_surface
        : variant === "filled" ? Colors.on_primary
        : variant === "tonal" ? Colors.on_secondary_container
        : variant === "outlined" ? Colors.on_surface_variant
        : Colors.primary
    readonly property color container: variant === "filled" ? (enabled ? Colors.primary : Colors.on_surface)
        : variant === "tonal" ? (enabled ? Colors.secondary_container : Colors.on_surface)
        : "transparent"

    implicitHeight: spec.h
    implicitWidth: Math.max(58, row.implicitWidth + spec.pad * 2)
    activeFocusOnTab: enabled

    Rectangle {
        id: shape
        anchors.fill: parent
        radius: mouse.pressed ? root.spec.pressedR : height / 2
        Behavior on radius { NumberAnimation { duration: Look.spatial.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: Look.spatial.bezier } }
        color: root.enabled || root.container.a === 0 ? root.container
            : Look.alpha(root.container, root.variant === "tonal" ? 0.12 : 0.1)
        border.width: root.variant === "outlined" ? 1 : 0
        border.color: root.enabled ? Colors.outline_variant : Look.alpha(Colors.on_surface, 0.1)
    }
    Rectangle {
        anchors.fill: parent
        radius: shape.radius
        color: root.content
        opacity: !root.enabled ? 0 : mouse.pressed ? Look.pressed : root.activeFocus ? Look.focus : mouse.containsMouse ? Look.hover : 0
        Behavior on opacity { NumberAnimation { duration: Look.effects.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: Look.effects.bezier } }
    }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: root.spec.gap
        opacity: root.enabled ? 1 : Look.disabled
        Icon {
            visible: root.icon !== ""
            anchors.verticalCenter: parent.verticalCenter
            name: root.icon
            size: root.spec.icon
            color: root.content
        }
        Txt {
            visible: root.text !== ""
            anchors.verticalCenter: parent.verticalCenter
            role: root.spec.role
            text: root.text
            color: root.content
        }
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
    Accessible.name: root.text || root.icon
    Accessible.onPressAction: root.clicked()
}
