import QtQuick

// M3's divider between list rows: 1 px of outline variant along a row's top, inset 64 px at each
// end, evenly. It shows only when a row is right above, so a group's first row (under
// its heading) has none and rows the search hides take theirs along. A row says it is one with
// `readonly property bool listRow: true`; a row wrapped with something of its own (a Wi-Fi network
// and its password field) is looked up through its wrapper.
Rectangle {
    x: 64
    width: parent.width - 128
    height: 1
    color: Colors.outline_variant
    visible: {
        const isRow = i => i.listRow === true || (i.children.length > 0 && i.children[0].listRow === true)
        // what shows right above the row; nothing above it in its wrapper: what's above the wrapper
        for (let at = parent, up = 0; at && at.parent && up < 2; at = at.parent, up++) {
            const k = Array.from(at.parent.children)   // (a QML list: indexOf only on a copy)
            for (let i = k.indexOf(at) - 1; i >= 0; i--)
                if (k[i].visible && k[i].height > 0) return isRow(k[i])
        }
        return false
    }
}
