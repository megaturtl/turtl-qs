import QtQuick
import Quickshell
import Quickshell.Io
import ".." as Shell
import "../primitives" as Primitives

Primitives.WidgetShell {
    id: root

    contentWidth: content.implicitWidth
    tooltipText: coreText + "\n" + Shell.Theme.tooltipSeparator + "\nRAM:  " + Shell.Theme.formatBytes(memory.used) + " / " + Shell.Theme.formatBytes(memory.total) + "\nSwap: " + Shell.Theme.formatBytes(memory.swapUsed) + " / " + Shell.Theme.formatBytes(memory.swapTotal)

    property int overall: 0
    property string coreText: ""
    readonly property var memory: parseMemory(memoryFile.text())
    readonly property int memPercent: memory.total > 0 ? Math.round(memory.used / memory.total * 100) : 0
    property string temperature: "N/A"
    property var previousCpu: ({})
    property string temperaturePath: ""

    function parseStat(line) {
        const fields = line.trim().split(/\s+/);
        let total = 0;
        for (let index = 1; index < fields.length; index++)
            total += Number(fields[index]) || 0;
        return {
            idle: Number(fields[4]) || 0,
            total: total
        };
    }

    function percent(current, previous) {
        if (!previous)
            return 0;
        const totalDelta = current.total - previous.total;
        const idleDelta = current.idle - previous.idle;
        return totalDelta <= 0 || idleDelta < 0 ? 0 : Math.max(0, Math.round((1 - idleDelta / totalDelta) * 100));
    }

    function parseMemory(memoryText) {
        const values = {};
        for (const line of memoryText.split("\n")) {
            const match = line.match(/^(MemTotal|MemAvailable|SwapTotal|SwapFree):\s+(\d+)/);
            if (match)
                values[match[1]] = Number(match[2]) * 1024;
        }
        const total = values.MemTotal || 0;
        const used = Math.max(0, total - (values.MemAvailable || 0));
        const totalSwap = values.SwapTotal || 0;
        return {
            total: total,
            used: used,
            swapTotal: totalSwap,
            swapUsed: Math.max(0, totalSwap - (values.SwapFree || 0))
        };
    }

    function updateCpu(cpuText) {
        const samples = {};
        let text = "";
        let coreCount = 0;
        for (const line of cpuText.split("\n")) {
            const match = /^(cpu\d*)\s/.exec(line);
            if (!match)
                continue;
            const name = match[1];
            samples[name] = parseStat(line);
            if (name === "cpu")
                continue;
            if (coreCount > 0)
                text += coreCount % 2 ? "  " : "\n";
            text += `Core ${name.slice(3)}: ${percent(samples[name], previousCpu[name])}%`;
            coreCount++;
        }
        if (!samples.cpu)
            return;
        overall = percent(samples.cpu, previousCpu.cpu);
        coreText = text;
        previousCpu = samples;
    }

    function updateTemp(rawTemperature) {
        const value = rawTemperature.trim();
        if (!/^-?\d+$/.test(value) || !Number.isFinite(Number(value))) {
            temperature = "N/A";
            temperaturePath = "";
            return;
        }
        temperature = Math.round(Number(value) / 1000) + "°";
    }

    function poll() {
        cpuFile.reload();
        memoryFile.reload();
        if (temperaturePath)
            temperatureFile.reload();
    }

    function pad3(value) {
        return String(value).padStart(3);
    }

    Row {
        id: content
        anchors.centerIn: parent
        spacing: 8

        Primitives.ThemeText {
            text: "󰍛" + root.pad3(root.overall) + "%"
            color: Shell.Theme.mauve
        }

        Primitives.ThemeText {
            text: "󰔏 " + root.pad3(root.temperature)
            color: Shell.Theme.peach
        }

        Primitives.ThemeText {
            text: " " + root.pad3(root.memPercent) + "%"
            color: Shell.Theme.blue
        }
    }

    FileView {
        id: cpuFile
        path: "/proc/stat"
        onTextChanged: root.updateCpu(text())
    }

    FileView {
        id: memoryFile
        path: "/proc/meminfo"
    }

    Process {
        id: temperaturePathProcess
        command: ["sh", Quickshell.shellPath("helpers/temperature-path.sh")]
        stdout: StdioCollector {
            onStreamFinished: root.temperaturePath = text.trim()
        }
        stderr: StdioCollector {}
    }

    FileView {
        id: temperatureFile
        path: root.temperaturePath
        printErrors: false
        onTextChanged: if (path)
            root.updateTemp(text())
        onLoadFailed: root.updateTemp("")
    }

    Component.onCompleted: temperaturePathProcess.running = true

    Timer {
        interval: 10000
        running: !root.temperaturePath
        repeat: true
        onTriggered: if (!temperaturePathProcess.running)
            temperaturePathProcess.running = true
    }

    Timer {
        interval: Shell.Theme.hardwarePollInterval
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: root.poll()
    }
}
