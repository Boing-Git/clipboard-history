import QtQuick
import QtQuick.Layouts

// A page of the app the way SettingsList lays one out: a column at most 880 px wide, centred,
// scrolling, with an optional note on top. Its children go into the column (ListRow, Heading, …);
// `header` items (tabs, a search bar) stay put above it, M3's pinned bar: a hairline under them
// once something has scrolled underneath.
Item {
    id: page
    property string note: ""
    default property alias content: col.data
    property alias header: top.data
    // SettingsList's choice menu: menu.open(item, options, labels, current, pick)
    readonly property alias menu: choices
    // the bottom is near (a screen or so away): an endless list loads its next page (Discover)
    signal nearEnd()

    ColumnLayout {
        id: top
        width: Math.min(page.width, 880)
        x: (page.width - width) / 2
        spacing: 0
    }
    Rectangle {
        visible: top.implicitHeight > 0 && scroll.contentY > 0
        y: top.implicitHeight
        z: 1
        width: page.width
        height: 1
        color: Colors.outline_variant
    }

    Flickable {
        id: scroll
        anchors.fill: parent
        anchors.topMargin: top.implicitHeight
        contentHeight: col.implicitHeight + 24
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        onContentYChanged: if (contentHeight - contentY - height < 900) page.nearEnd()
        onContentHeightChanged: if (contentHeight - contentY - height < 900) page.nearEnd()
        ColumnLayout {
            id: col
            width: Math.min(scroll.width, 880)
            x: (scroll.width - width) / 2
            spacing: 0
            Txt {
                visible: page.note !== ""
                Layout.fillWidth: true
                Layout.leftMargin: 16
                Layout.bottomMargin: 8
                role: "bodyMedium"
                wrapMode: Text.Wrap
                text: page.note
                color: Colors.on_surface_variant
            }
        }
    }
    // the keyboard's focus stays in sight: Tab onto a row below the fold scrolls to it
    Connections {
        target: page.Window.window
        function onActiveFocusItemChanged() {
            const it = page.Window.window ? page.Window.window.activeFocusItem : null
            for (let p = it ? it.parent : null; p; p = p.parent) {
                if (p !== col)
                    continue
                const y = it.mapToItem(col, 0, 0).y
                if (y < scroll.contentY)
                    scroll.contentY = Math.max(0, y - 16)
                else if (y + it.height > scroll.contentY + scroll.height)
                    scroll.contentY = Math.max(0, Math.min(scroll.contentHeight - scroll.height, y + it.height - scroll.height + 16))
                return
            }
        }
    }
    ChoiceMenu { id: choices; anchors.fill: parent; z: 10 }
}
