pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.components
import qs.services
import qs.theme

ColumnLayout {
    id: root

    signal back

    spacing: 8

    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        IconButton {
            icon: "arrow_back"
            size: 36
            onClicked: root.back()
        }

        Txt {
            Layout.fillWidth: true
            text: "sound"
            role: "titleL"
        }
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 8
        Layout.rightMargin: 8
        spacing: 8

        Icon {
            name: Audio.bluetooth ? "headphones" : "speaker"
            size: 18
            color: Colours.primary
        }

        Txt {
            Layout.fillWidth: true
            text: Audio.deviceName + (Audio.bluetooth && Audio.codec ? ` · ${Audio.codec}` : "")
            role: "labelL"
            color: Colours.primary
        }
    }

    Slider {
        Layout.fillWidth: true
        icon: Audio.icon
        value: Audio.muted ? 0 : Audio.volume
        showValue: true
        onMoved: v => Audio.setVolume(v)
    }

    Txt {
        Layout.fillWidth: true
        Layout.topMargin: 6
        Layout.leftMargin: 8
        text: "apps"
        role: "labelL"
        color: Colours.primary
    }

    Txt {
        Layout.fillWidth: true
        Layout.leftMargin: 8
        visible: Audio.streams.length === 0
        text: "nothing is playing sound"
        role: "bodyM"
        color: Colours.fgSurfaceVariant
    }

    Repeater {
        model: Audio.streams

        RowLayout {
            id: row

            required property var modelData
            readonly property string iconName: Audio.streamIcon(modelData)

            Layout.fillWidth: true
            spacing: 10

            Item {
                Layout.preferredWidth: 36
                Layout.preferredHeight: 36

                IconImage {
                    anchors.centerIn: parent
                    implicitSize: 26
                    visible: status === Image.Ready
                    source: row.iconName ? Quickshell.iconPath(row.iconName, true) : ""
                    opacity: Audio.streamMuted(row.modelData) ? 0.4 : 1
                }

                Icon {
                    anchors.centerIn: parent
                    visible: !row.iconName || Quickshell.iconPath(row.iconName, true) === ""
                    name: "music_note"
                    size: 22
                    color: Colours.fgSurfaceVariant
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Audio.toggleStreamMute(row.modelData)
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Txt {
                    Layout.fillWidth: true
                    text: Audio.streamName(row.modelData)
                    role: "labelM"
                    color: Colours.fgSurfaceVariant
                }

                Slider {
                    Layout.fillWidth: true
                    icon: Audio.streamMuted(row.modelData) ? "volume_off" : "volume_up"
                    value: Audio.streamMuted(row.modelData) ? 0 : Audio.streamVolume(row.modelData)
                    showValue: true
                    onMoved: v => Audio.setStreamVolume(row.modelData, v)
                }
            }
        }
    }
}
