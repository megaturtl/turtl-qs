pragma Singleton

import Quickshell.Services.Pipewire

PwObjectTracker {
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var audio: sink?.audio ?? null

    objects: sink ? [sink] : []
}
