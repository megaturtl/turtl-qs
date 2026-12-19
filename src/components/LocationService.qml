pragma Singleton

import QtQuick
import QtPositioning

QtObject {
    readonly property alias coordinates: source.fix

    function refresh() {
        if (!source.valid) {
            source.fix = null;
        } else if (!fixTimeout.running) {
            // GeoClue providers can timestamp fixes at whole-second resolution.
            source.requestedAt = Math.floor(Date.now() / 1000) * 1000;
            source.previousTimestamp = source.position.timestamp.getTime();
            fixTimeout.start();
        }
    }

    property Timer refreshTimeout: Timer {
        id: fixTimeout
        interval: 15000
        onTriggered: source.fix = null
    }

    property PositionSource positionSource: PositionSource {
        id: source

        property var fix: null
        property double requestedAt: 0
        property double previousTimestamp: NaN

        name: "geoclue2"
        active: fixTimeout.running
        preferredPositioningMethods: PositionSource.NonSatellitePositioningMethods
        PluginParameter {
            name: "desktopId"
            value: "turtl-qs"
        }

        function acceptFix(coordinates) {
            if (fixTimeout.running) {
                fixTimeout.stop();
                fix = coordinates;
            }
        }

        onPositionChanged: {
            if (!fixTimeout.running || !position.latitudeValid || !position.longitudeValid)
                return;
            const timestamp = position.timestamp.getTime();
            if (!(timestamp >= requestedAt) || timestamp === previousTimestamp)
                return;

            // Let GeoClue finish dispatching the update before stopping the source.
            Qt.callLater(acceptFix, {
                latitude: position.coordinate.latitude,
                longitude: position.coordinate.longitude
            });
        }
        onSourceErrorChanged: {
            if (fixTimeout.running && sourceError !== PositionSource.NoError) {
                fixTimeout.stop();
                fix = null;
            }
        }
    }
}
