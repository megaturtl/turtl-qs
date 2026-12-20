import QtQuick
import Quickshell
import ".." as Shell

PopupWindow {
    id: root

    required property Item target

    visible: false
    color: "transparent"

    mask: Region {
        width: 0
        height: 0
    }

    anchor.item: target
    anchor.edges: Edges.Bottom | Edges.Left
    anchor.gravity: Edges.Bottom | Edges.Right
    anchor.adjustment: PopupAdjustment.All

    function scheduleAnchorUpdate() {
        if (visible)
            anchorUpdateTimer.restart();
    }

    Rectangle {
        anchors.fill: parent
        radius: Shell.Theme.bubbleRadius
        color: Shell.Theme.mantle
        border.color: Shell.Theme.bubbleBorder
        border.width: 1
    }

    Timer {
        id: anchorUpdateTimer
        interval: 0
        onTriggered: {
            if (root.visible)
                root.anchor.updateAnchor();
        }
    }

    Connections {
        target: root.target

        function onXChanged() {
            root.scheduleAnchorUpdate();
        }
        function onYChanged() {
            root.scheduleAnchorUpdate();
        }
        function onWidthChanged() {
            root.scheduleAnchorUpdate();
        }
        function onHeightChanged() {
            root.scheduleAnchorUpdate();
        }
    }
}
