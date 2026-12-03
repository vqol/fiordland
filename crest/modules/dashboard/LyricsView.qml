pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import qs.components
import qs.services
import qs.theme
import "../../utils/lrc.js" as Lrc

Item {
    id: root

    readonly property bool synced: Lyrics.lines.length > 0
    readonly property bool hasPlain: !synced && Lyrics.plain !== "" && Lyrics.status === "ready"
    property bool userScrolled: false
    property real clock: Lyrics.position
    readonly property color sungColour: Colours.primary
    readonly property color restColour: Colours.mix(Colours.fgSurface, Colours.surface, 0.5)

    Behavior on clock {
        enabled: Media.playing && !Motion.reduced
        NumberAnimation {
            duration: 160
        }
    }

    clip: true

    Rectangle {
        anchors.fill: parent
        radius: Style.rLg
        color: Colours.alpha(Colours.surfaceContainerLowest, 0.35)
    }

    Timer {
        id: resume

        interval: 3500
        onTriggered: root.userScrolled = false
    }

    // one jump per line change: contentY snaps to the new centre at once,
    // then every line is pushed back by the same distance and springs home
    // on its own short delay, so the column settles like jelly. only
    // transforms move, the list itself never re-lays out mid-animation.
    signal kick(real delta)

    function recentre(animate: bool): void {
        const i = Math.max(0, Lyrics.current);
        const item = list.itemAtIndex(i);
        if (!item) {
            list.positionViewAtIndex(i, ListView.Center);
            return;
        }
        const target = Math.max(list.originY, Math.min(item.y + item.height / 2 - list.height / 2, list.contentHeight - list.height + list.originY));
        const delta = target - list.contentY;
        if (Math.abs(delta) < 0.5)
            return;
        list.contentY = target;
        if (animate && !Motion.reduced)
            root.kick(delta);
    }

    Connections {
        target: Lyrics

        function onCurrentChanged(): void {
            if (!root.userScrolled)
                root.recentre(true);
        }
    }

    onUserScrolledChanged: if (!userScrolled)
        recentre(true)
    onHeightChanged: Qt.callLater(recentre, false)

    ListView {
        id: list

        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        visible: root.synced
        model: Lyrics.lines
        spacing: 10
        cacheBuffer: height
        boundsBehavior: Flickable.StopAtBounds
        highlightRangeMode: ListView.NoHighlightRange
        header: Item {
            height: list.height / 2 - 22
        }
        footer: Item {
            height: list.height / 2 - 22
        }

        onCountChanged: Qt.callLater(root.recentre, false)
        onMovementStarted: {
            root.userScrolled = true;
            resume.stop();
        }
        onMovementEnded: resume.restart()

        delegate: Item {
            id: line

            required property var modelData
            required property int index
            readonly property int dist: index - Lyrics.current
            readonly property bool now: dist === 0
            readonly property bool past: dist < 0
            readonly property bool karaoke: now && (line.modelData.words?.length ?? 0) > 0
            readonly property var word: karaoke ? Lrc.wordAt(line.modelData.words, root.clock + 0.1) : null
            readonly property bool lit: karaoke && word !== null
            // distance falloff: the active line is full size, neighbours
            // shrink and fade the further away they sit
            readonly property real far: Math.min(Math.abs(dist), 4)

            // translation left over from the last jump, and how fast it is
            // closing; the speed drives the smear
            property real lag: 0
            property real lastLag: 0
            property real speed: 0
            readonly property real smear: Math.min(Math.abs(speed) / 40, 1)
            readonly property bool blurOn: !Perf.lowEnd && smear > 0.15

            // neighbours sit a little further from the active line
            property real push: now ? 0 : Math.sign(dist) * (4 + far * 3)

            Behavior on push {
                SpringDefault {}
            }

            width: list.width
            height: body.implicitHeight + 12
            z: now ? 1 : 0

            onLagChanged: {
                speed = lag - lastLag;
                lastLag = lag;
                if (!settle.running)
                    speed = 0;
            }

            Connections {
                target: root

                function onKick(delta: real): void {
                    // lines far off screen skip the animation entirely
                    if (Math.abs(line.dist) > 7) {
                        settle.stop();
                        line.lag = 0;
                        line.speed = 0;
                        return;
                    }
                    settle.stop();
                    line.lag += delta;
                    line.lastLag = line.lag;
                    // lines below the new one trail more, so the column
                    // stretches then snaps back together
                    pause.duration = Math.max(0, line.dist + 1) * 28 + Math.max(0, -line.dist) * 10;
                    settle.start();
                }
            }

            SequentialAnimation {
                id: settle

                onFinished: {
                    line.lag = 0;
                    line.speed = 0;
                }

                PauseAnimation {
                    id: pause
                }

                SpringAnimation {
                    target: line
                    property: "lag"
                    to: 0
                    spring: 3.2
                    damping: 0.22
                    mass: 1
                    epsilon: 0.25
                }
            }

            Txt {
                id: body

                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: line.lit ? Lrc.markup(line.modelData.words, i => i < line.word.index ? root.sungColour : i > line.word.index ? root.restColour : Colours.mix(root.restColour, root.sungColour, 0.35 + 0.65 * line.word.progress)) : line.modelData.text || "♪"
                textFormat: line.lit ? Text.StyledText : Text.PlainText
                role: "titleM"
                emphasis: line.now
                wrapMode: Text.Wrap
                maximumLineCount: 3
                color: line.now ? Colours.primary : Colours.fgSurface
                opacity: (line.now ? 1 : line.past ? 0.4 - line.far * 0.06 : 0.62 - line.far * 0.1) * (1 - line.smear * 0.35)
                scale: line.now ? 1.1 : 0.94 - line.far * 0.02
                transformOrigin: Item.Center
                transform: [
                    Translate {
                        // neighbours get pushed away from the active line
                        y: line.lag + line.push
                    },
                    Scale {
                        // jelly stretch along the direction of travel
                        origin.x: body.width / 2
                        origin.y: body.height / 2
                        xScale: 1 - line.smear * 0.03
                        yScale: 1 + line.smear * 0.18
                    }
                ]

                // real blur only while moving fast; the layer is dropped
                // the moment the line settles, so idle cost is zero
                layer.enabled: line.blurOn
                layer.effect: MultiEffect {
                    blurEnabled: true
                    blurMax: 12
                    blur: line.smear * 0.6
                }

                Behavior on scale {
                    SpringDefault {}
                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: Motion.durMedium
                        easing.type: Easing.OutCubic
                    }
                }

                Behavior on color {
                    ColorEase {}
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (Media.length > 0)
                        Media.seek(line.modelData.time / Media.length);
                    root.userScrolled = false;
                }
            }
        }
    }

    Flickable {
        anchors.fill: parent
        anchors.margins: 16
        visible: root.hasPlain
        contentHeight: plainText.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        Txt {
            id: plainText

            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: Lyrics.plain
            role: "bodyL"
            wrapMode: Text.Wrap
            elide: Text.ElideNone
            maximumLineCount: 100000
        }
    }

    ColumnLayout {
        anchors.centerIn: parent
        visible: !root.synced && !root.hasPlain
        spacing: 10

        LoadingIndicator {
            Layout.alignment: Qt.AlignHCenter
            visible: Lyrics.status === "loading" || Lyrics.status === "idle"
            running: visible
            color: Colours.primary
        }

        Icon {
            Layout.alignment: Qt.AlignHCenter
            visible: !(Lyrics.status === "loading" || Lyrics.status === "idle")
            name: Lyrics.status === "instrumental" ? "piano" : Lyrics.status === "offline" ? "cloud_off" : "lyrics"
            size: 32
            color: Colours.fgSurfaceVariant
        }

        Txt {
            Layout.alignment: Qt.AlignHCenter
            text: ({ loading: "finding lyrics…", idle: "finding lyrics…", instrumental: "instrumental", offline: "couldn't reach lrclib" })[Lyrics.status] ?? "no lyrics for this one"
            role: "titleS"
            color: Colours.fgSurfaceVariant
        }

        PillButton {
            Layout.alignment: Qt.AlignHCenter
            visible: Lyrics.status === "none" || Lyrics.status === "offline"
            text: "try again"
            onClicked: Lyrics.retry()
        }
    }
}
