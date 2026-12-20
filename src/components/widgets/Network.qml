import QtQuick
import Quickshell.Io
import Quickshell.Networking
import ".." as Shell
import "../primitives" as Primitives

Primitives.WidgetShell {
    id: root

    property string defaultRouteInterface: ""
    readonly property var activeDevice: selectDevice(Networking.devices?.values ?? [], defaultRouteInterface)
    readonly property string interfaceName: activeDevice?.name ?? ""
    readonly property var connectedNetwork: {
        if (activeDevice?.type !== DeviceType.Wifi)
            return null;
        return (activeDevice.networks?.values ?? []).find(network => network?.connected) ?? null;
    }
    readonly property string connectionType: activeDevice?.type === DeviceType.Wired ? "wired" : connectedNetwork ? "wifi" : "offline"
    property string ipAddress: ""
    property real rxRate: 0
    property real txRate: 0
    property real previousRx: 0
    property real previousTx: 0
    property double previousSampleMs: 0
    property string addressRequestInterface: ""

    contentWidth: label.implicitWidth
    tooltipText: {
        if (root.connectionType === "wired")
            return root.ipAddress.length > 0 ? `${root.interfaceName}\n${root.ipAddress}` : root.interfaceName;
        const network = root.connectedNetwork;
        if (!network)
            return "Not connected";
        const signal = Math.round(network.signalStrength * 100);
        const ipLine = root.ipAddress.length > 0 ? `\nIP: ${root.ipAddress}` : "";
        return `${network.name} · ${root.interfaceName}${ipLine}\nSignal: ${signal}%`;
    }

    function selectDevice(devices, route) {
        let wired = null;
        let wifi = null;
        for (const device of devices) {
            if (!device?.connected)
                continue;
            if (route && device.name === route)
                return device;
            if (!wired && device.type === DeviceType.Wired)
                wired = device;
            else if (!wifi && device.type === DeviceType.Wifi)
                wifi = device;
        }
        return wired ?? wifi;
    }

    function wifiIcon(strength) {
        if (strength > 0.8)
            return "󰤨";
        if (strength > 0.6)
            return "󰤥";
        if (strength > 0.4)
            return "󰤢";
        return "󰤟";
    }

    function formatSpeed(value) {
        let unit = 0;
        while (value >= 1024 && unit < 2) {
            value /= 1024;
            unit++;
        }
        const text = value >= 100 ? value.toFixed(1) : value.toFixed(2).padStart(5);
        return text + "BKM"[unit];
    }

    function consumeTraffic(output) {
        if (interfaceName.length === 0)
            return;
        const lines = output.split("\n");
        const line = lines.find(candidate => candidate.trim().startsWith(`${interfaceName}:`));
        if (!line)
            return;
        const fields = line.trim().split(":")[1].trim().split(/\s+/);
        const received = Number(fields[0]);
        const sent = Number(fields[8]);
        const now = Date.now();
        const seconds = (now - previousSampleMs) / 1000;
        if (previousSampleMs > 0 && seconds > 0) {
            rxRate = Math.max(0, received - previousRx) / seconds;
            txRate = Math.max(0, sent - previousTx) / seconds;
        }
        previousRx = received;
        previousTx = sent;
        previousSampleMs = now;
    }

    function refreshAddress() {
        if (!interfaceName || ipProcess.running)
            return;
        addressRequestInterface = interfaceName;
        ipProcess.exec(["ip", "-j", "-4", "address", "show", "dev", addressRequestInterface, "scope", "global"]);
    }

    function completeAddressRefresh(code, status, output) {
        const requested = addressRequestInterface;
        addressRequestInterface = "";
        if (requested !== interfaceName) {
            refreshAddress();
            return;
        }
        if (code !== 0 || status !== 0)
            return;
        try {
            const devices = JSON.parse(output);
            const addresses = [];
            for (const device of devices)
                for (const address of device.addr_info ?? [])
                    addresses.push(`${address.local}/${address.prefixlen}`);
            ipAddress = addresses.join("\n");
        } catch (_) {
            // Keep the last successful sample on invalid output.
        }
    }

    onInterfaceNameChanged: {
        ipAddress = "";
        addressRequestInterface = "";
        previousRx = 0;
        previousTx = 0;
        previousSampleMs = 0;
        rxRate = 0;
        txRate = 0;
        refreshAddress();
        if (interfaceName)
            trafficFile.reload();
    }

    Primitives.ThemeText {
        id: label
        anchors.centerIn: parent
        text: {
            if (root.connectionType === "wired")
                return "󰈀 LAN";
            const network = root.connectedNetwork;
            if (!network)
                return "󰤭 Offline";
            return `${root.wifiIcon(network.signalStrength)}  ⇣ ${root.formatSpeed(root.rxRate)} ⇡ ${root.formatSpeed(root.txRate)}`;
        }
        color: root.connectionType === "offline" ? Shell.Theme.red : Shell.Theme.teal
    }

    Process {
        id: routeProcess
        command: ["ip", "-j", "-4", "route", "show", "default"]
        stdout: StdioCollector {
            id: routeOutput
        }
        onExited: (code, status) => {
            if (code !== 0 || status !== 0)
                return;
            try {
                root.defaultRouteInterface = JSON.parse(routeOutput.text).find(route => route.dev)?.dev ?? "";
            } catch (_) {
                // Keep the last successful sample on invalid output.
            }
        }
    }

    FileView {
        id: trafficFile
        path: "/proc/net/dev"
        onLoaded: root.consumeTraffic(text())
    }

    Process {
        id: ipProcess
        stdout: StdioCollector {
            id: addressOutput
        }
        onExited: (code, status) => root.completeAddressRefresh(code, status, addressOutput.text)
    }

    Timer {
        interval: Shell.Theme.networkAddressRefreshInterval
        running: root.interfaceName.length > 0
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refreshAddress()
    }

    Timer {
        interval: Shell.Theme.networkTrafficInterval
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!routeProcess.running)
            routeProcess.running = true
    }

    Timer {
        interval: Shell.Theme.networkTrafficInterval
        running: root.interfaceName.length > 0
        repeat: true
        onTriggered: trafficFile.reload()
    }
}
