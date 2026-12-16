import QtQuick
import QtQuick.Layouts

// A group's name above its rows, as SettingsList's (title small, primary)
Txt {
    Layout.fillWidth: true
    Layout.leftMargin: 16
    Layout.topMargin: 16
    Layout.bottomMargin: 4
    role: "titleSmall"
    color: Colors.primary
}
