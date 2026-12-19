import QtQuick
import ".." as Shell
import "../primitives" as Primitives

Item {
    id: root

    implicitWidth: current ? weatherText.implicitWidth + Shell.Theme.bubblePadding * 2 : 0
    implicitHeight: Shell.Theme.widgetHeight

    property var current: null
    property var updatedAt: null
    property var request: null
    property string place: ""
    property string placeKey: ""

    // GET a JSON url and call back with the parsed object, or null on any failure.
    function get(url, callback) {
        const xhr = new XMLHttpRequest();
        xhr.open("GET", url);
        xhr.setRequestHeader("User-Agent", "turtl-qs");
        xhr.setRequestHeader("Accept-Language", "en");
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE)
                return;
            let data = null;
            if (xhr.status === 200) {
                try {
                    data = JSON.parse(xhr.responseText);
                } catch (error) {}
            }
            callback(data);
        };
        xhr.send();
        return xhr;
    }

    function isValidReading(reading) {
        return reading && Number.isFinite(reading.temperature_2m) && Number.isInteger(reading.weather_code) && (reading.is_day === 0 || reading.is_day === 1);
    }

    function fetchWeather(coordinates) {
        if (!coordinates)
            return cancelRequest();
        if (request)
            return;

        const {
            latitude,
            longitude
        } = coordinates;
        lookupPlace(coordinates);

        const xhr = get(`https://api.open-meteo.com/v1/forecast?latitude=${latitude}&longitude=${longitude}&current=temperature_2m,weather_code,is_day&temperature_unit=celsius`, data => {
            if (root.request !== xhr)
                return;
            requestTimeout.stop();
            root.request = null;
            root.current = isValidReading(data?.current) ? data.current : null;
            if (root.current)
                root.updatedAt = new Date();
        });
        request = xhr;
        requestTimeout.start();
    }

    // Looks up the suburb only when location has moved by around 100m
    function lookupPlace(coordinates) {
        const key = `${coordinates.latitude.toFixed(3)},${coordinates.longitude.toFixed(3)}`;
        if (key === placeKey)
            return;
        placeKey = key;
        place = "";

        get(`https://nominatim.openstreetmap.org/reverse?format=jsonv2&zoom=14&lat=${coordinates.latitude}&lon=${coordinates.longitude}`, data => {
            if (key !== root.placeKey)
                return;
            const address = data?.address;
            root.place = address ? address.suburb || address.city_district || address.town || address.village || address.city || "" : "";
            if (!root.place)
                root.placeKey = ""; // retry on the next fetch
        });
    }

    // Uses the last known fix for an instant update, or asks for a new one.
    function refresh() {
        const coordinates = Shell.LocationService.coordinates;
        if (coordinates)
            fetchWeather(coordinates);
        else
            Shell.LocationService.refresh();
    }

    function openForecast() {
        const coordinates = Shell.LocationService.coordinates;
        if (!coordinates)
            return Qt.openUrlExternally("https://www.windy.com/");
        const latitude = coordinates.latitude.toFixed(3);
        const longitude = coordinates.longitude.toFixed(3);
        Qt.openUrlExternally(`https://www.windy.com/${latitude}/${longitude}?${latitude},${longitude},9`);
    }

    function cancelRequest() {
        const xhr = request;
        request = null;
        requestTimeout.stop();
        current = null;
        xhr?.abort();
    }

    Primitives.Bubble {
        anchors.fill: parent
        visible: root.current !== null
        hovered: mouse.containsMouse
    }

    Primitives.ThemeText {
        id: weatherText
        anchors.centerIn: parent
        visible: root.current !== null
        text: root.current ? Shell.Theme.weatherIcon(root.current.weather_code, root.current.is_day) + " " + Math.round(root.current.temperature_2m) + "°C" : ""
        color: Shell.Theme.sky
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: function (mouse) {
            if (mouse.button === Qt.MiddleButton)
                root.refresh();
            else
                root.openForecast();
        }
    }

    Shell.BarTooltip {
        target: mouse
        text: [root.place, root.updatedAt ? "Updated at " + Qt.formatTime(root.updatedAt, "HH:mm") : ""].filter(line => line).concat(["────────────────", "Left · view forecast", "Middle · refresh"]).join("\n")
        hovered: mouse.containsMouse
    }

    Connections {
        target: Shell.LocationService
        function onCoordinatesChanged() {
            root.fetchWeather(Shell.LocationService.coordinates);
        }
    }

    Timer {
        id: requestTimeout
        interval: 10000
        onTriggered: root.cancelRequest()
    }

    Timer {
        interval: Shell.Theme.weatherPollInterval
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: if (!root.request)
            Shell.LocationService.refresh()
    }

    Component.onDestruction: root.cancelRequest()
}
