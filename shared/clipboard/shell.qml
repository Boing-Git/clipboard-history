//@ pragma AppId dotfiles.clipboard
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "settings"

// Clipboard: what you copied lately, in a window of its own, whichever shell runs, or none.
// cliphist keeps it (Hyprland's autostart stores each copy). Pick one and it's copied again
// (paste it with Ctrl+V); × takes one out of the history. Type to search; Enter copies the top
// one; Esc closes.
//
//   scripts/clipboard      Super + V ; again while it's open, it closes
//
// M3E, checked: a pinned 56 px search bar, one-line list rows (56 px, 72 with a picture), the
// state layers of the settings app's ListRow.
ShellRoot {
    id: app
    IpcHandler {
        target: "clipboard"
        function toggle(): void { Qt.exit(0) }
    }

    property var items: []              // { id, text, line, picture }
    property bool loaded: false
    // the newest 100; pictures are decoded where only you can read them, for their thumbnails
    readonly property string pictures: Quickshell.env("XDG_RUNTIME_DIR") + "/dotfiles-clipboard"
    Process {
        running: true
        command: ["bash", "-c", "umask 077; mkdir -p \"$1\"; cliphist list | head -n 100 | while IFS=$'\\t' read -r id text; do "
            + "case $text in '[[ binary data'*) [ -s \"$1/$id\" ] || cliphist decode \"$id\" > \"$1/$id\";; esac; "
            + "printf '%s\\t%s\\n' \"$id\" \"$text\"; done", "_", app.pictures]
        stdout: StdioCollector {
            onStreamFinished: {
                app.items = text.split("\n").filter(l => l.includes("\t")).map(l => {
                    const tab = l.indexOf("\t"), id = l.slice(0, tab), t = l.slice(tab + 1)
                    const pic = /^\[\[ binary data (\S+ \S+) (\w+) (\d+)x(\d+)/.exec(t)
                    return pic ? { id: id, line: l, picture: "file://" + app.pictures + "/" + id,
                                   text: "Picture, " + pic[3] + " × " + pic[4], about: pic[2].toUpperCase() + ", " + pic[1] }
                               : { id: id, line: l, picture: "", text: t, about: "" }
                })
                app.loaded = true
            }
        }
    }
    property string query: ""
    readonly property var shown: items.filter(i => i.text.toLowerCase().includes(query.toLowerCase().trim()))

    function copy(it) {
        if (!it) return
        // detached: the copy outlives the window; the id goes in as an argument, never as code
        Quickshell.execDetached(["bash", "-c", "cliphist decode \"$1\" | wl-copy", "_", it.id])
        Qt.exit(0)
    }
    function remove(it) {
        Quickshell.execDetached(["bash", "-c", "printf '%s\\n' \"$1\" | cliphist delete", "_", it.line])
        app.items = app.items.filter(i => i.id !== it.id)
    }

    FloatingWindow {
        id: win
        title: "Clipboard"
        visible: true
        implicitWidth: 560
        implicitHeight: 640
        minimumSize: Qt.size(360, 360)
        color: Colors.surface
        onClosed: Qt.exit(0)
        Shortcut { sequences: [StandardKey.Close, StandardKey.Quit, "Escape"]; onActivated: Qt.exit(0) }

        Page {
            anchors.fill: parent
            anchors.topMargin: 16
            header: [
                SearchBar {
                    id: bar
                    Layout.fillWidth: true
                    Layout.leftMargin: 16
                    Layout.rightMargin: 16
                    Layout.bottomMargin: 8
                    placeholder: "Search what you copied"
                    Component.onCompleted: focusInput()
                    onTextChanged: app.query = text
                    onAccepted: app.copy(app.shown[0])
                }
            ]
            Txt {
                visible: app.loaded && !app.shown.length
                Layout.fillWidth: true
                Layout.margins: 16
                role: "bodyMedium"
                wrapMode: Text.Wrap
                color: Colors.on_surface_variant
                text: app.items.length ? "Nothing you copied matches “" + app.query + "”."
                                       : "Nothing copied yet. What you copy shows here."
            }
            Repeater {
                model: app.shown
                ListRow {
                    id: row
                    required property var modelData
                    icon: "content_paste"
                    image: modelData.picture
                    imageSize: 56
                    label: modelData.text
                    help: modelData.about
                    clickable: true
                    onClicked: app.copy(modelData)
                    IconButton { icon: "close"; tip: "Take it out of the history"; onClicked: app.remove(row.modelData) }
                }
            }
        }
    }
}
