import QtQuick
import QtQuick.Effects

// M3E's vertical menu, to the spec: surface container, 16 px corners, elevation 2, 4 px around
// its items; each item 44 px, inset 4 px, label large; the picked one a tertiary-container pill
// with 12 px corners (concentric with the menu's) and a check in front, every label lined up
// after the check's place; the layer under the pointer (or the keys) on any other one 4 px round,
// as M3E's own menu draws it. 112 to 280 px wide. It unrolls out of the button that opened it
// (from one item's height to its own, away from the button, on M3E's expressive fast spatial
// spring; the fade on fast effects) and rolls back up into it. open(item, options, labels,
// current, pick, swatches) shows it under the item (above it when there's no room); swatches,
// one list of colour roles per option, show the colour each option paints. A click outside, or
// Escape, closes it; the arrows and Enter pick from the keyboard.
Item {
    id: menu
    visible: false
    z: 100

    property var options: []
    property var labels: []
    property var current
    property var _pick: null
    property var swatches: null
    // the button it comes out of: its right edge, its top and height
    property real _x: 0
    property real _y: 0
    property real _h: 0
    // false while it shrinks back into the button (it takes no clicks then)
    property bool shown: false
    // the keys moved the highlight (moving the pointer takes it back)
    property bool keyed: false
    property Item _from: null           // the button that opened it: the keyboard goes back there

    function open(item, opts, labs, cur, pick, sw) {
        const p = item.mapToItem(menu, 0, 0)
        _from = item
        options = opts
        labels = labs || []
        current = cur
        _pick = pick
        swatches = sw || null
        _x = p.x + item.width
        _y = p.y
        _h = item.height
        keyed = false
        shown = true
        visible = true
        list.currentIndex = Math.max(0, opts.indexOf(cur))
        list.positionViewAtIndex(list.currentIndex, ListView.Center)
        list.forceActiveFocus()
        shrink.stop()
        grow.restart()
    }
    function close() {
        if (!shown) return
        shown = false
        if (_from && _from.activeFocusOnTab) _from.forceActiveFocus()
        grow.stop()
        shrink.restart()
    }
    function pickAt(i) { const f = _pick; close(); if (f && i >= 0 && i < options.length) f(options[i]) }
    function labelOf(i) { return labels && labels[i] !== undefined ? labels[i] : String(options[i]) }

    MouseArea { anchors.fill: parent; enabled: menu.shown; onClicked: menu.close(); onWheel: wheel => wheel.accepted = true }

    // the menu and its shadow, unrolling out of the button
    Item {
        id: pop
        enabled: menu.shown
        width: Math.max(112, Math.min(280, measure.implicitWidth + 4 + 12 + 20 + 12 + 16 + 4 + (menu.swatches ? 34 + 8 : 0)))
        height: Math.min(list.contentHeight + 8, 44 * 8 + 8)
        x: Math.max(8, Math.min(menu.width - width - 8, menu._x - width))
        readonly property bool below: menu._y + menu._h + 4 + height <= menu.height - 8
        y: below ? menu._y + menu._h + 4 : Math.max(8, menu._y - height - 4)
        opacity: 0
        // 0: rolled up to one item, 1: all of it (a little past while the spring overshoots)
        property real s: 0

        RectangularShadow {
            anchors.fill: box
            radius: box.radius
            offset.y: 2
            blur: 8
            spread: 1
            color: Qt.rgba(0, 0, 0, 0.3)
        }
        Rectangle {
            id: box
            width: parent.width
            // from its button's side: down when it's below the button, up when above
            height: Math.min(parent.height, 52) + (parent.height - Math.min(parent.height, 52)) * pop.s
            y: pop.below ? 0 : parent.height - height
            radius: Look.cornerLarge
            color: Colors.surface_container
            clip: true
            ListView {
                id: list
                x: 4
                width: parent.width - 8
                height: pop.height - 8
                // the side away from the button is what unrolls
                y: pop.below ? 4 : box.height - pop.height + 4
                model: menu.options
                boundsBehavior: Flickable.StopAtBounds
                keyNavigationEnabled: true
                highlightFollowsCurrentItem: false
                Keys.onPressed: menu.keyed = true
                Keys.onEscapePressed: menu.close()
                Keys.onReturnPressed: menu.pickAt(currentIndex)
                Keys.onEnterPressed: menu.pickAt(currentIndex)
                Keys.onSpacePressed: menu.pickAt(currentIndex)
                onCurrentIndexChanged: if (menu.keyed) positionViewAtIndex(currentIndex, ListView.Contain)
                delegate: Item {
                    id: item
                    required property var modelData
                    required property int index
                    readonly property bool on: menu.current === modelData
                    width: ListView.view.width
                    height: 44
                    Rectangle {
                        anchors.fill: parent
                        radius: item.on ? Look.cornerMedium : Look.cornerExtraSmall
                        color: item.on ? Colors.tertiary_container : "transparent"
                        Rectangle {
                            anchors.fill: parent
                            radius: parent.radius
                            color: item.on ? Colors.on_tertiary_container : Colors.on_surface
                            opacity: hit.pressed ? Look.pressed : hit.containsMouse || (menu.keyed && item.ListView.isCurrentItem) ? Look.hover : 0
                        }
                    }
                    Icon {
                        x: 12
                        anchors.verticalCenter: parent.verticalCenter
                        visible: item.on
                        name: "check"
                        size: 20
                        color: Colors.on_tertiary_container
                    }
                    Txt {
                        x: 12 + 20 + 12
                        width: parent.width - x - 16 - (menu.swatches ? 34 + 8 : 0)
                        anchors.verticalCenter: parent.verticalCenter
                        role: "labelLarge"
                        elide: Text.ElideRight
                        text: menu.labelOf(item.index)
                        color: item.on ? Colors.on_tertiary_container : Colors.on_surface
                    }
                    Swatch {
                        visible: !!menu.swatches
                        anchors.right: parent.right
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        roles: menu.swatches ? menu.swatches[item.index] || [] : []
                    }
                    MouseArea {
                        id: hit
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onContainsMouseChanged: if (containsMouse) { menu.keyed = false; list.currentIndex = item.index }
                        onClicked: menu.pickAt(item.index)
                    }
                }
            }
        }
    }

    ParallelAnimation {
        id: grow
        NumberAnimation { target: pop; property: "s"; to: 1; duration: Look.pop.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: Look.pop.bezier }
        NumberAnimation { target: pop; property: "opacity"; to: 1; duration: Look.effects.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: Look.effects.bezier }
    }
    // back up into the button: quicker and without the bounce
    ParallelAnimation {
        id: shrink
        NumberAnimation { target: pop; property: "s"; to: 0; duration: Look.effects.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: Look.effects.bezier }
        NumberAnimation { target: pop; property: "opacity"; to: 0; duration: Look.effects.duration; easing.type: Easing.BezierSpline; easing.bezierCurve: Look.effects.bezier }
        onFinished: menu.visible = false
    }

    // the widest label, for the menu's width
    Txt {
        id: measure
        visible: false
        role: "labelLarge"
        text: { let w = ""; for (let i = 0; i < menu.options.length; i++) { const l = menu.labelOf(i); if (l.length > w.length) w = l } return w }
    }
}
