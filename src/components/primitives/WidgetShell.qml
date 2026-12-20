import QtQuick
import ".." as Shell

MouseArea {
    id: root

    property bool hovered: containsMouse
    property real contentWidth: 0
    property string tooltipText: ""
    property alias bubble: bubbleItem

    hoverEnabled: true
    implicitWidth: visible ? contentWidth + 2 * Shell.Theme.bubblePadding : 0
    implicitHeight: Shell.Theme.widgetHeight

    Bubble {
        id: bubbleItem
        anchors.fill: parent
        hovered: root.hovered
    }

    Shell.BarTooltip {
        target: root
        text: root.tooltipText
        hovered: root.hovered
    }
}
