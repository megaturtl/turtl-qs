import QtQuick
import ".." as Shell
import "../primitives" as Primitives

Primitives.WidgetShell {
    id: root

    contentWidth: label.implicitWidth
    hovered: containsMouse && !calendar.visible
    tooltipText: Qt.formatDateTime(now, "HH:mm:ss · ddd MMM dd")
    onClicked: {
        root.now = new Date();
        calendar.visible = !calendar.visible;
    }

    property date now: new Date()

    Primitives.ThemeText {
        id: label
        anchors.centerIn: parent
        text: Qt.formatDateTime(root.now, "HH:mm · ddd MMM dd")
        color: Shell.Theme.lavender
    }

    ClockCalendar {
        id: calendar
        target: root
        today: new Date(root.now.getFullYear(), root.now.getMonth(), root.now.getDate())
    }

    Timer {
        interval: Shell.Theme.clockInterval
        repeat: true
        running: true
        onTriggered: root.now = new Date()
    }
}
