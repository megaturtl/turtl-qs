import QtQuick
import "primitives" as Primitives

Primitives.BarPopup {
    id: root

    property string text: ""
    property bool hovered: false

    implicitWidth: label.implicitWidth + 24
    implicitHeight: label.implicitHeight + 14

    Primitives.ThemeText {
        id: label
        anchors.centerIn: parent
        text: root.text
        color: Theme.text
        font.pixelSize: 13
    }

    Timer {
        id: showTimer
        interval: Theme.tooltipDelay
        onTriggered: {
            if (root.hovered && root.text.length > 0)
                root.visible = true;
        }
    }

    onHoveredChanged: {
        if (root.hovered)
            showTimer.restart();
        else {
            showTimer.stop();
            root.visible = false;
        }
    }

    onTextChanged: {
        if (root.hovered)
            showTimer.restart();
    }

    onTargetChanged: {
        showTimer.stop();
        root.visible = false;
    }
}
