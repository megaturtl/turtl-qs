import QtQuick
import ".." as Shell
import "../primitives" as Primitives

Primitives.BarPopup {
    id: root

    property var workspace: null
    property bool hovered: false
    property int revision: 0
    required property var iconResolver
    required property var titleResolver

    property real canvasWidth: 224
    property bool hasMonitorGeometry: workspace?.monitor?.width > 0 && workspace?.monitor?.height > 0
    property int monitorTransform: workspace?.monitor?.lastIpcObject?.transform ?? 0
    property bool monitorRotated: monitorTransform === 1 || monitorTransform === 3
    property real monitorX: hasMonitorGeometry ? workspace.monitor.x : 0
    property real monitorY: hasMonitorGeometry ? workspace.monitor.y : 0
    property real monitorWidth: hasMonitorGeometry ? (monitorRotated ? workspace.monitor.height : workspace.monitor.width) / Math.max(1, workspace.monitor.scale) : 1920
    property real monitorHeight: hasMonitorGeometry ? (monitorRotated ? workspace.monitor.width : workspace.monitor.height) / Math.max(1, workspace.monitor.scale) : 1080

    implicitWidth: workspaceCanvas.width + 16
    implicitHeight: workspaceCanvas.height + 16

    function workspaceToplevels() {
        root.revision;
        return root.workspace?.toplevels?.values ?? [];
    }

    function updateVisibility() {
        if (!hovered || workspaceToplevels().length === 0) {
            showTimer.stop();
            visible = false;
            return;
        }

        if (!visible)
            showTimer.restart();
    }

    onHoveredChanged: updateVisibility()
    onWorkspaceChanged: updateVisibility()
    onRevisionChanged: updateVisibility()
    onTargetChanged: {
        showTimer.stop();
        visible = false;
    }

    Item {
        id: workspaceCanvas
        anchors.centerIn: parent
        width: root.canvasWidth
        readonly property real scaleFactor: width / root.monitorWidth
        height: root.monitorHeight * scaleFactor
        clip: true

        Repeater {
            model: root.workspaceToplevels()

            delegate: Rectangle {
                id: windowPreview
                required property var modelData

                readonly property var ipc: modelData.lastIpcObject

                x: ((ipc?.at?.[0] ?? root.monitorX) - root.monitorX) * workspaceCanvas.scaleFactor
                y: ((ipc?.at?.[1] ?? root.monitorY) - root.monitorY) * workspaceCanvas.scaleFactor
                width: (ipc?.size?.[0] ?? 0) * workspaceCanvas.scaleFactor
                height: (ipc?.size?.[1] ?? 0) * workspaceCanvas.scaleFactor
                visible: width > 0 && height > 0
                radius: Shell.Theme.bubbleRadius - 2
                color: Shell.Theme.surface0
                clip: true

                Image {
                    source: root.iconResolver(windowPreview.modelData)
                    anchors.centerIn: parent
                    width: 32
                    height: 32
                    fillMode: Image.PreserveAspectFit
                }

                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: title.implicitHeight + 8
                    color: Shell.Theme.withAlpha(Shell.Theme.mantle, 0.88)

                    Primitives.ThemeText {
                        id: title
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.margins: 6
                        text: root.titleResolver(windowPreview.modelData)
                        color: Shell.Theme.text
                        font.pixelSize: 11
                        elide: Text.ElideRight
                    }
                }
            }
        }
    }

    Timer {
        id: showTimer
        interval: Shell.Theme.tooltipDelay
        onTriggered: {
            if (root.hovered && root.workspaceToplevels().length > 0)
                root.visible = true;
        }
    }
}
