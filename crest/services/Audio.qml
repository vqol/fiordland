pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs.config

Singleton {
    id: root

    readonly property bool demo: Config.demo
    property real demoVolume: 0.62
    property bool demoMuted: false

    readonly property PwNode sink: demo ? null : Pipewire.defaultAudioSink
    readonly property PwNode source: demo ? null : Pipewire.defaultAudioSource
    readonly property bool ready: demo || (sink?.ready ?? false)
    readonly property real volume: demo ? demoVolume : (sink?.audio?.volume ?? 0)
    readonly property bool muted: demo ? demoMuted : (sink?.audio?.muted ?? false)
    readonly property bool micMuted: demo ? false : (source?.audio?.muted ?? false)
    readonly property string icon: muted || volume <= 0.001 ? "volume_off" : volume < 0.34 ? "volume_mute" : volume < 0.67 ? "volume_down" : "volume_up"
    readonly property string deviceName: demo ? "Speakers" : (sink?.description || sink?.nickname || sink?.name || "")

    // per-app playback streams. pipewire lists every node, so keep only
    // output streams that carry audio and belong to an application
    readonly property var streams: demo ? demoStreams : Pipewire.nodes.values.filter(n => n.isStream && !n.isSink && n.audio && (n.properties?.["media.class"] ?? "") === "Stream/Output/Audio")
    property var demoStreams: [
        { id: 1, name: "Spotify", icon: "spotify", volume: 0.8, muted: false },
        { id: 2, name: "Firefox", icon: "firefox", volume: 0.55, muted: false }
    ]

    // bluetooth output: pipewire tags bluez sinks with the active codec
    readonly property bool bluetooth: demo ? true : (sink?.properties?.["device.api"] ?? "") === "bluez5"
    readonly property string btAddress: demo ? "4C:87:5D:10:22:31" : (sink?.properties?.["api.bluez5.address"] ?? "")
    readonly property string codec: demo ? "LDAC" : fmtCodec(sink?.properties?.["api.bluez5.codec"] ?? "")

    signal changed

    function fmtCodec(c: string): string {
        const names = { sbc: "SBC", sbc_xq: "SBC XQ", aac: "AAC", aptx: "aptX", aptx_hd: "aptX HD", aptx_ll: "aptX LL", aptx_ll_duplex: "aptX LL", ldac: "LDAC", lc3: "LC3", lc3plus_h3: "LC3plus", opus_05: "Opus", opus_g: "Opus", faststream: "FastStream", cvsd: "CVSD", msbc: "mSBC" };
        return names[c] ?? c.toUpperCase();
    }

    function streamName(n: var): string {
        if (demo)
            return n.name;
        const p = n.properties ?? {};
        return p["application.name"] || n.description || n.nickname || n.name || "app";
    }

    function streamIcon(n: var): string {
        if (demo)
            return n.icon;
        const p = n.properties ?? {};
        return p["application.icon-name"] || (p["application.process.binary"] ?? "").toLowerCase() || "";
    }

    function streamVolume(n: var): real {
        return demo ? n.volume : (n.audio?.volume ?? 0);
    }

    function streamMuted(n: var): bool {
        return demo ? n.muted : (n.audio?.muted ?? false);
    }

    function setStreamVolume(n: var, v: real): void {
        const val = Math.max(0, Math.min(1, v));
        if (demo) {
            n.volume = val;
            n.muted = false;
            demoStreams = demoStreams.slice();
        } else if (n.ready && n.audio) {
            n.audio.muted = false;
            n.audio.volume = val;
        }
    }

    function toggleStreamMute(n: var): void {
        if (demo) {
            n.muted = !n.muted;
            demoStreams = demoStreams.slice();
        } else if (n.ready && n.audio) {
            n.audio.muted = !n.audio.muted;
        }
    }

    function setVolume(v: real): void {
        const val = Math.max(0, Math.min(1, v));
        if (demo) {
            demoVolume = val;
            demoMuted = false;
        } else if (sink?.ready && sink.audio) {
            sink.audio.muted = false;
            sink.audio.volume = val;
        }
    }

    function toggleMute(): void {
        if (demo)
            demoMuted = !demoMuted;
        else if (sink?.ready && sink.audio)
            sink.audio.muted = !sink.audio.muted;
    }

    function toggleMic(): void {
        if (!demo && source?.ready && source.audio)
            source.audio.muted = !source.audio.muted;
    }

    PwObjectTracker {
        objects: [root.sink, root.source].filter(n => n).concat(root.streams)
    }

    Connections {
        target: root.sink?.audio ?? null
        ignoreUnknownSignals: true

        function onVolumeChanged(): void {
            root.changed();
        }

        function onMutedChanged(): void {
            root.changed();
        }
    }
}
