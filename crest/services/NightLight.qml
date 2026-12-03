pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import "../utils/sun.js" as Sun

Singleton {
    id: root

    readonly property bool enabled: Config.nightLight.enabled
    readonly property int temperature: Math.max(2500, Math.min(6000, Config.nightLight.temperature))
    readonly property string schedule: Config.nightLight.schedule
    readonly property bool scheduled: schedule === "sun" || schedule === "custom"

    // minutes since local midnight, refreshed every minute
    property int now: 0
    property var today: new Date()

    readonly property bool guessed: Config.nightLight.latitude === 0 && Config.nightLight.longitude === 0
    readonly property var sun: Sun.times(today, guessed ? 45 : Config.nightLight.latitude, guessed ? Sun.guessLongitude(today) : Config.nightLight.longitude)
    readonly property int startMin: schedule === "sun" ? sun.sunset : Sun.parse(Config.nightLight.start, 1200)
    readonly property int endMin: schedule === "sun" ? sun.sunrise : Sun.parse(Config.nightLight.end, 420)
    readonly property string startLabel: Sun.fmt(startMin)
    readonly property string endLabel: Sun.fmt(endMin)
    readonly property bool inWindow: scheduled && Sun.within(now, startMin, endMin)

    // tapping the tile while a schedule runs flips it until the next
    // scheduled change, then the schedule takes over again
    property bool override: false
    readonly property bool active: scheduled ? inWindow !== override : enabled

    onInWindowChanged: override = false
    onScheduleChanged: override = false

    function toggle(): void {
        if (scheduled)
            override = !override;
        else
            Config.nightLight.enabled = !Config.nightLight.enabled;
    }

    function refresh(): void {
        const d = new Date();
        today = d;
        now = d.getHours() * 60 + d.getMinutes();
    }

    Component.onCompleted: refresh()

    Timer {
        running: root.scheduled
        interval: 30000
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    Process {
        running: root.active && !Config.demo && Config.loaded
        command: ["hyprsunset", "-t", String(root.temperature)]
    }
}
