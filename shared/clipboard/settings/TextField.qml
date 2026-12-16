import QtQuick

// An M3 filled text field, to the token: 56 px, surface-container-highest, 4 px top corners,
// a 1 px active indicator (2 px primary while typing, the error colour when `error`), the
// label in body large that floats up to body small, the text in body large, an optional suffix,
// and supporting text under it. Enter (or leaving it) hands the text over: accepted(text).
Item {
    id: root
    property string label
    property string text
    property string suffix
    property string supporting
    property bool error: false
    property bool readOnly: false
    property bool mono: false
    // TextInput.Password for a secret
    property int echoMode: TextInput.Normal
    signal edited(string text)
    signal accepted(string text)
    // Enter only (accepted also fires when the field loses focus)
    signal submitted(string text)
    readonly property alias typed: input.text
    function clear() { input.text = "" }
    function focusInput() { input.forceActiveFocus() }

    readonly property bool floated: input.activeFocus || input.text !== ""
    readonly property color accent: error ? Colors.error : Colors.primary
    implicitWidth: 280
    implicitHeight: 56 + (supporting !== "" ? 4 + 16 : 0)

    Rectangle {
        id: box
        width: parent.width
        height: 56
        color: Colors.surface_container_highest
        topLeftRadius: Look.cornerExtraSmall
        topRightRadius: Look.cornerExtraSmall
        Rectangle {
            anchors.fill: parent
            topLeftRadius: Look.cornerExtraSmall
            topRightRadius: Look.cornerExtraSmall
            color: Colors.on_surface
            opacity: hover.containsMouse && !input.activeFocus && !root.readOnly ? Look.hover : 0
        }
        // the active indicator
        Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width
            height: input.activeFocus || root.error ? 2 : 1
            color: input.activeFocus || root.error ? root.accent : hover.containsMouse ? Colors.on_surface : Colors.on_surface_variant
        }
        Txt {
            x: 16
            y: root.floated ? 8 : (56 - height) / 2
            role: root.floated ? "bodySmall" : "bodyLarge"
            text: root.label
            color: input.activeFocus || root.error ? root.accent : Colors.on_surface_variant
            Behavior on y { NumberAnimation { duration: Look.spatial.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: Look.spatial.bezier } }
        }
        TextInput {
            id: input
            x: 16
            y: root.label ? 24 : (56 - height) / 2
            width: parent.width - 32 - (suffixText.visible ? suffixText.implicitWidth + 8 : 0)
            text: root.text
            readOnly: root.readOnly
            echoMode: root.echoMode
            color: Colors.on_surface
            font.family: root.mono ? Look.mono : Look.font
            font.pixelSize: Look.type.bodyLarge[0]
            font.letterSpacing: root.mono ? 0 : Look.type.bodyLarge[2]
            selectByMouse: true
            selectionColor: Colors.primary
            selectedTextColor: Colors.on_primary
            cursorDelegate: Rectangle { width: 2; color: root.accent; visible: input.cursorVisible }
            clip: true
            onTextEdited: root.edited(text)
            onEditingFinished: root.accepted(text)
            onAccepted: root.submitted(text)
        }
        Txt {
            id: suffixText
            visible: root.suffix !== ""
            anchors.right: parent.right
            anchors.rightMargin: 16
            y: input.y + (input.height - height) / 2
            role: "bodyLarge"
            text: root.suffix
            color: Colors.on_surface_variant
        }
        MouseArea { id: hover; anchors.fill: parent; z: -1; hoverEnabled: true; cursorShape: root.readOnly ? Qt.ArrowCursor : Qt.IBeamCursor; onClicked: input.forceActiveFocus() }
    }
    Txt {
        visible: root.supporting !== ""
        anchors.top: box.bottom
        anchors.topMargin: 4
        x: 16
        width: parent.width - 32
        role: "bodySmall"
        elide: Text.ElideRight
        text: root.supporting
        color: root.error ? Colors.error : Colors.on_surface_variant
    }
    // the text follows `text` again once it has been handed over
    function reset() { input.text = Qt.binding(() => root.text) }
}
