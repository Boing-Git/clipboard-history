pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The settings every shell shares (Settings app → All shells), kept in one file for all of them:
// $XDG_STATE_HOME/dotfiles-shared.json. Each shell follows it live and any of them may change one,
// so switching shells never changes a setting.
//   Shared.dnd   Shared.set("dnd", true)
Singleton {
    readonly property bool dnd: store.dnd                     // Do not disturb: notifications wait, unless urgent
    readonly property string textFont: store.textFont         // every shell's words
    readonly property real musicStretch: store.musicStretch   // how far the music stretches album art
    readonly property bool assistant: store.assistant         // Ask the AI
    readonly property bool automations: store.automations
    readonly property bool mascot: store.mascot
    readonly property bool omniOpen: store.omniOpen           // OmniAction (Super + X) offers Open, Open with, Satty
    readonly property bool omniShare: store.omniShare         // and Share (scripts/parts/omniaction.py reads both)
    readonly property string lockTime: store.lockTime         // the lock screen's time: "12" (1:05), "12ap" (1:05 PM), "24" (13:05), "off"
    readonly property string lockDate: store.lockDate         // and its date: "long" (Wednesday 16 December), "short" (Wed 16 Dec), "numbers" (16/12/2026), "off"
    // the lock screen's time and date, as set ("" when off)
    function lockTimeText(d) { const f = { "12": "h:mm", "12ap": "h:mm AP", "24": "HH:mm" }[lockTime]; return f ? Qt.formatTime(d, f) : "" }
    function lockDateText(d) { const f = { long: "dddd d MMMM", short: "ddd d MMM", numbers: "d/M/yyyy" }[lockDate]; return f ? Qt.formatDate(d, f) : "" }

    function set(key, value) { store[key] = value }

    // What Qt can draw for a wallpaper at `path`: the file, or for a HEIC / HEIF (which Qt can't
    // read) the PNG scripts/wallpaper makes of it (`wallpaper readable`), the same in every picker
    readonly property string heicDir: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/wallpaper-heic"
    function picture(path) { return /\.hei[cf]$/i.test(path) ? heicDir + path + ".png" : path }

    FileView {
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/dotfiles-shared.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        JsonAdapter {
            id: store
            property bool dnd: false
            property string textFont: "Google Sans Flex"
            property real musicStretch: 0.3
            property bool assistant: true
            property bool automations: true
            property bool mascot: true
            property bool omniOpen: true
            property bool omniShare: true
            property string lockTime: "12"
            property string lockDate: "long"
        }
    }
}
