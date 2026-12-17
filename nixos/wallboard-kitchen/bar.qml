// The Bar: Home, Browse, Keyboard and TV along the bottom of the screen
// (CONTEXT.md). It shows where the Wallboard is and answers every touch, and
// it decides nothing (ADR 0028).
//
// Quickshell, not Waybar: under touch, Waybar's custom modules never get
// :active, and GTK3 leaves :hover stuck after a touch, so a press could not
// be shown. Qt Quick has real press states.
//
// Where the Wallboard is comes from sway itself: the workspace in front, and
// whether the dashboard browser shows a page Home Assistant asked for. The
// keyboard, a slow TV and Appearance come from files the session's commands
// keep in its runtime directory (the declaration's places).
//
// Styled after the dashboard's Flatwhite theme, in its Light or Dark as
// Appearance says: a latte or espresso strip with frosted pills on it. The
// glass is drawn, not blurred by the compositor.

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.I3

ShellRoot {
    // Flatwhite's colours, in the Appearance the Wallboard has.
    QtObject {
        id: palette
        property bool light: false

        readonly property color stripStart: light ? "#fbf1e4" : "#3a2416"
        readonly property color stripMiddle: light ? "#e6d3bc" : "#21150e"
        readonly property color stripEnd: light ? "#c9a585" : "#140c08"
        readonly property color edge: light ? Qt.rgba(1, 1, 1, 0.6) : Qt.rgba(1, 1, 1, 0.09)
        readonly property color well: light ? Qt.rgba(1, 1, 1, 0.42) : Qt.rgba(1, 238 / 255, 220 / 255, 0.09)
        readonly property color pressed: light ? Qt.rgba(1, 1, 1, 0.75) : Qt.rgba(1, 236 / 255, 216 / 255, 0.28)
        readonly property color raised: light ? Qt.rgba(1, 1, 1, 0.86) : Qt.rgba(1, 236 / 255, 216 / 255, 0.2)
        readonly property color rim: light ? Qt.rgba(1, 1, 1, 0.95) : Qt.rgba(1, 1, 1, 0.42)
        readonly property color rimSoft: light ? Qt.rgba(40 / 255, 30 / 255, 20 / 255, 0.12) : Qt.rgba(1, 1, 1, 0.14)
        readonly property real sheen: light ? 0.5 : 0.1
        readonly property color active: light ? "#ffb648" : "#ffbf5e"
        readonly property color activeText: "#2b1a02"
        readonly property color text: light ? "#12161d" : "#faf3ec"
        readonly property color muted: light ? "#434b58" : Qt.rgba(240 / 255, 226 / 255, 212 / 255, 0.72)
    }

    PanelWindow {
        id: bar

        readonly property string runtime: Quickshell.env("XDG_RUNTIME_DIR")
        readonly property string front: I3.focusedWorkspace ? I3.focusedWorkspace.name : ""
        property string address: ""
        property bool keyboardUp: false
        property bool busy: false

        // Home or Browse, or neither while a page Home Assistant asked for shows.
        readonly property Item place: front === "@BROWSE_WORKSPACE@" ? browse
            : front === "@DASHBOARD_WORKSPACE@" && address === "" ? home : null

        anchors { left: true; right: true; bottom: true }
        implicitHeight: 72
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "wallboard-bar"
        color: palette.stripMiddle

        FileView {
            path: bar.runtime + "/@PAGE_ADDRESS@"
            watchChanges: true
            onFileChanged: reload()
            onLoaded: bar.address = text().trim()
        }
        FileView {
            path: bar.runtime + "/@KEYBOARD_UP@"
            watchChanges: true
            onFileChanged: reload()
            onLoaded: bar.keyboardUp = text().trim() === "ON"
        }
        FileView {
            path: bar.runtime + "/@TV_BUSY@"
            watchChanges: true
            onFileChanged: reload()
            onLoaded: bar.busy = text().trim() !== ""
        }
        FileView {
            path: bar.runtime + "/@LIGHT_OR_DARK@"
            watchChanges: true
            onFileChanged: reload()
            onLoaded: palette.light = text().trim() === "Light"
        }

        // Latte or espresso, with a crema glow at one end.
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: palette.stripStart }
                GradientStop { position: 0.45; color: palette.stripMiddle }
                GradientStop { position: 1.0; color: palette.stripEnd }
            }
        }
        Rectangle {
            anchors { left: parent.left; right: parent.right; top: parent.top }
            height: 1
            color: palette.edge
        }

        Item {
            id: buttons
            anchors.centerIn: parent
            width: row.width
            height: row.height

            // The current place, sliding to it when it changes.
            Rectangle {
                id: highlight
                readonly property Item target: bar.place
                width: home.width
                height: home.height
                radius: height / 2
                color: palette.raised
                border.color: palette.rim
                border.width: 1
                x: target ? target.x : 0
                opacity: target ? 1 : 0
                Behavior on x { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                Behavior on opacity { NumberAnimation { duration: 160 } }
            }

            Row {
                id: row
                spacing: 18

                BarButton { id: home; palette: palette; icon: 0xF02DC; label: "Home"; command: ["@PAGE@", "home"] }
                BarButton { id: browse; palette: palette; icon: 0xF059F; label: "Browse"; command: ["@PAGE@", "browse"] }
                BarButton {
                    palette: palette
                    icon: 0xF030C; label: "Keyboard"; command: ["@KEYBOARD@", "toggle"]
                    lit: bar.keyboardUp
                }
                BarButton {
                    palette: palette
                    icon: bar.busy ? 0xF0772 : 0xF0502; label: "TV"; command: ["@SHOWING@", "tv"]
                    spinning: bar.busy
                }
            }
        }
    }

    // A frosted pill. The press shows as the finger lands; the command runs
    // as it lifts, so a window that covers the Bar meanwhile, as TV does,
    // cancels the press instead of leaving it stuck.
    component BarButton: Item {
        id: button
        property QtObject palette
        property int icon
        property string label
        property var command
        property bool lit: false
        property bool spinning: false

        width: 188
        height: 60

        Process { id: run; command: button.command }

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: button.lit ? button.palette.active
                : touch.pressed ? button.palette.pressed
                : button.palette.well
            border.color: touch.pressed ? button.palette.rim : button.palette.rimSoft
            border.width: 1
            scale: touch.pressed ? 0.94 : 1
            Behavior on scale { NumberAnimation { duration: 90 } }
            Behavior on color { ColorAnimation { duration: 90 } }

            // A sheen along the top edge.
            Rectangle {
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 1 }
                height: parent.height / 2
                radius: parent.radius
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, button.lit ? 0.3 : button.palette.sheen) }
                    GradientStop { position: 1.0; color: "transparent" }
                }
            }
        }

        Column {
            anchors.centerIn: parent
            spacing: 0

            Text {
                id: glyph
                anchors.horizontalCenter: parent.horizontalCenter
                text: String.fromCodePoint(button.icon)
                font.family: "Material Design Icons"
                font.pixelSize: 30
                color: button.lit ? button.palette.activeText : button.palette.text
                RotationAnimator on rotation {
                    running: button.spinning
                    from: 0; to: 360; duration: 900
                    loops: Animation.Infinite
                    onStopped: glyph.rotation = 0
                }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: button.label
                font.pixelSize: 15
                font.weight: Font.Medium
                color: button.lit ? button.palette.activeText : button.palette.muted
            }
        }

        MouseArea {
            id: touch
            anchors.fill: parent
            onClicked: run.startDetached()
        }
    }
}
