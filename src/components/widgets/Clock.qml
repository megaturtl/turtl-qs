import QtQuick
import ".." as Shell
import "../primitives" as Primitives

Primitives.WidgetShell {
    id: root

    contentWidth: label.implicitWidth
    hovered: containsMouse && !calendar.visible
    tooltipText: root.longTime
    onClicked: {
        root.updateTime();
        calendar.visible = !calendar.visible;
    }

    property string shortTime: ""
    property string longTime: ""
    property date today: new Date()

    function updateTime() {
        const now = new Date();
        shortTime = Qt.formatDateTime(now, "HH:mm · ddd MMM dd");
        longTime = Qt.formatDateTime(now, "HH:mm:ss · ddd MMM dd");
        if (today.getFullYear() !== now.getFullYear() || today.getMonth() !== now.getMonth() || today.getDate() !== now.getDate())
            today = now;
    }

    Primitives.ThemeText {
        id: label
        anchors.centerIn: parent
        text: root.shortTime
        color: Shell.Theme.lavender
    }

    ClockCalendar {
        id: calendar
        target: root
        today: root.today
    }

    Timer {
        interval: Shell.Theme.clockInterval
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: root.updateTime()
    }
}
