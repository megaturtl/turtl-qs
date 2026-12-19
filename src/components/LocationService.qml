pragma Singleton

import QtQuick
import QtPositioning

QtObject {
    readonly property alias coordinates: source.fix

    function refresh() {
        if (!source.valid)
            source.fix = null;
        else if (!source.active)
            source.update(15000);
    }

    property PositionSource positionSource: PositionSource {
        id: source

        property var fix: null

        name: "geoclue2"
        preferredPositioningMethods: PositionSource.NonSatellitePositioningMethods
        PluginParameter {
            name: "desktopId"
            value: "turtl-qs"
        }

        onPositionChanged: {
            if (active)
                fix = position.latitudeValid && position.longitudeValid ? {
                    latitude: position.coordinate.latitude,
                    longitude: position.coordinate.longitude
                } : null;
        }
        onSourceErrorChanged: if (sourceError !== PositionSource.NoError)
            fix = null
    }
}
