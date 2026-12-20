import QtQuick
import ".." as Shell
import "../primitives" as Primitives

Primitives.BarPopup {
    id: root

    required property date today

    readonly property var locale: Qt.locale()
    readonly property date monthStart: new Date(today.getFullYear(), today.getMonth(), 1)
    readonly property int firstDayOffset: (monthStart.getDay() + 7 - locale.firstDayOfWeek) % 7
    readonly property int daysInMonth: new Date(today.getFullYear(), today.getMonth() + 1, 0).getDate()
    readonly property int cellSize: 32

    implicitWidth: cellSize * 7 + 24
    implicitHeight: content.implicitHeight + 24

    Column {
        id: content
        anchors.centerIn: parent
        spacing: 8

        Primitives.ThemeText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDate(root.today, "MMMM yyyy")
            color: Shell.Theme.text
        }

        Row {
            Repeater {
                model: 7

                delegate: Primitives.ThemeText {
                    required property int index

                    width: root.cellSize
                    height: root.cellSize
                    text: root.locale.dayName((root.locale.firstDayOfWeek + index - 1) % 7 + 1, Locale.ShortFormat)
                    color: Shell.Theme.subtext0
                    font.pixelSize: 12
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }
        }

        Grid {
            columns: 7

            Repeater {
                model: Math.ceil((root.firstDayOffset + root.daysInMonth) / 7) * 7

                delegate: Rectangle {
                    required property int index
                    readonly property int day: index - root.firstDayOffset + 1
                    readonly property bool inMonth: day > 0 && day <= root.daysInMonth
                    readonly property bool isToday: inMonth && day === root.today.getDate()

                    width: root.cellSize
                    height: root.cellSize
                    radius: Shell.Theme.bubbleRadius
                    color: isToday ? Shell.Theme.lavender : "transparent"

                    Primitives.ThemeText {
                        anchors.centerIn: parent
                        text: parent.inMonth ? parent.day : ""
                        color: parent.isToday ? Shell.Theme.mantle : Shell.Theme.text
                    }
                }
            }
        }
    }
}
