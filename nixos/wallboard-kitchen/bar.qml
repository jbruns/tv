// The Bar: Home, Browse, Keyboard, TV and More along the bottom of the
// screen, and the Drawer More opens (CONTEXT.md). It shows where the
// Wallboard is and answers every touch, and it decides nothing (ADR 0028).
//
// Quickshell, not Waybar: under touch, Waybar's custom modules never get
// :active, and GTK3 leaves :hover stuck after a touch, so a press could not
// be shown. Qt Quick has real press states.
//
// Where the Wallboard is comes from sway itself: the workspace in front, and
// whether the dashboard browser shows a page Home Assistant asked for. The
// keyboard, a slow TV, Appearance and Sound come from files the session's
// commands keep in its runtime directory (the declaration's places).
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
        id: flatwhite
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

    // One Bar, and one Drawer, for each screen sway offers. Powering the
    // screen off takes it away from Qt, and a window left without its screen
    // never comes back to it; a screen that returns gets a fresh pair, which
    // reads where the Wallboard is from sway and the session's files.
    Variants {
        model: Quickshell.screens

        Scope {
            id: shown
            required property ShellScreen modelData

            PanelWindow {
                id: bar
                screen: shown.modelData

                readonly property string runtime: Quickshell.env("XDG_RUNTIME_DIR")
                readonly property string front: I3.focusedWorkspace ? I3.focusedWorkspace.name : ""
                property string address: ""
                property bool keyboardUp: false
                property bool busy: false
                property bool drawerOpen: false
                property bool roomSpeaker: false

                // Home or Browse, or neither while a page Home Assistant asked for shows.
                readonly property Item place: front === "@BROWSE_WORKSPACE@" ? browse
                    : front === "@DASHBOARD_WORKSPACE@" && address === "" ? home : null

                // Anything that changes what is in front closes the Drawer: TV
                // covers the Bar, and the Drawer must not be found open behind it.
                onFrontChanged: drawerOpen = false

                anchors { left: true; right: true; bottom: true }
                implicitHeight: 72
                WlrLayershell.layer: WlrLayer.Top
                WlrLayershell.namespace: "wallboard-bar"
                color: flatwhite.stripMiddle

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
                    onLoaded: flatwhite.light = text().trim() === "Light"
                }
                FileView {
                    path: bar.runtime + "/@SOUND@"
                    watchChanges: true
                    onFileChanged: reload()
                    onLoaded: bar.roomSpeaker = text().trim() === "Room Speaker"
                }

                // Latte or espresso, with a crema glow at one end.
                Rectangle {
                    anchors.fill: parent
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: flatwhite.stripStart }
                        GradientStop { position: 0.45; color: flatwhite.stripMiddle }
                        GradientStop { position: 1.0; color: flatwhite.stripEnd }
                    }
                }
                Rectangle {
                    anchors { left: parent.left; right: parent.right; top: parent.top }
                    height: 1
                    color: flatwhite.edge
                }

                // A touch on the strip between buttons closes the Drawer too.
                MouseArea {
                    anchors.fill: parent
                    onClicked: bar.drawerOpen = false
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
                        color: flatwhite.raised
                        border.color: flatwhite.rim
                        border.width: 1
                        x: target ? target.x : 0
                        opacity: target ? 1 : 0
                        Behavior on x { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                        Behavior on opacity { NumberAnimation { duration: 160 } }
                    }

                    Row {
                        id: row
                        spacing: 18

                        // Every button but More closes the Drawer as it acts.
                        BarButton {
                            id: home; palette: flatwhite; icon: 0xF02DC; label: "Home"; command: ["@PAGE@", "home"]
                            onActivated: bar.drawerOpen = false
                        }
                        BarButton {
                            id: browse; palette: flatwhite; icon: 0xF059F; label: "Browse"; command: ["@PAGE@", "browse"]
                            onActivated: bar.drawerOpen = false
                        }
                        BarButton {
                            palette: flatwhite
                            icon: 0xF030C; label: "Keyboard"; command: ["@KEYBOARD@", "toggle"]
                            lit: bar.keyboardUp
                            onActivated: bar.drawerOpen = false
                        }
                        BarButton {
                            palette: flatwhite
                            icon: bar.busy ? 0xF0772 : 0xF0502; label: "TV"; command: ["@SHOWING@", "tv"]
                            spinning: bar.busy
                            onActivated: bar.drawerOpen = false
                        }
                        BarButton {
                            id: more
                            palette: flatwhite
                            icon: 0xF01D8; label: "More"
                            lit: bar.drawerOpen
                            onActivated: bar.drawerOpen = !bar.drawerOpen
                        }
                    }
                }
            }

            // The Drawer: the Bar's seldom-needed controls, in a glass panel above
            // More. Its window fills the screen above the Bar, which keeps its
            // reserved strip, so a touch anywhere outside the panel closes it, and
            // the Bar stays in reach below.
            PanelWindow {
                id: drawer
                screen: shown.modelData
                visible: bar.drawerOpen
                anchors { left: true; right: true; top: true; bottom: true }
                exclusionMode: ExclusionMode.Normal
                WlrLayershell.layer: WlrLayer.Top
                WlrLayershell.namespace: "wallboard-drawer"
                color: "transparent"

                // An armed Restart does not outlast the Drawer.
                onVisibleChanged: if (!visible) restartButton.armed = false

                MouseArea {
                    anchors.fill: parent
                    onClicked: bar.drawerOpen = false
                }

                Rectangle {
                    id: panel
                    // Over More: both windows span the screen's width from its left
                    // edge. Measured as the Drawer opens, once the Bar is laid out.
                    readonly property real moreCentre: bar.drawerOpen ? more.mapToItem(null, more.width / 2, 0).x : 0
                    x: Math.max(12, Math.min(drawer.width - width - 12, moreCentre - width / 2))
                    anchors { bottom: parent.bottom; bottomMargin: 12 }
                    width: drawerItems.width + 24
                    height: drawerItems.height + 24
                    radius: 30
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: flatwhite.stripStart }
                        GradientStop { position: 1.0; color: flatwhite.stripEnd }
                    }
                    border.color: flatwhite.edge
                    border.width: 1

                    // A touch on the panel itself, between its buttons, keeps it open.
                    MouseArea { anchors.fill: parent }

                    Column {
                        id: drawerItems
                        anchors.centerIn: parent
                        spacing: 12

                        // Sound: nothing is heard as it changes, so the Drawer
                        // says when it does. One touch switches it, and the
                        // Drawer stays open to show the change land.
                        Text {
                            width: soundButton.width
                            horizontalAlignment: Text.AlignHCenter
                            wrapMode: Text.WordWrap
                            text: "TV sound, from the next time TV starts"
                            font.pixelSize: 15
                            color: flatwhite.muted
                        }
                        BarButton {
                            id: soundButton
                            palette: flatwhite
                            icon: bar.roomSpeaker ? 0xF071F : 0xF04C3
                            label: bar.roomSpeaker ? "Room Speaker" : "Wallboard Speakers"
                            command: ["@SOUND_COMMAND@", bar.roomSpeaker ? "wallboard" : "room"]
                        }
                        BarButton {
                            id: restartButton
                            palette: flatwhite
                            icon: 0xF0709; label: "Restart"; command: ["@RESTART@"]
                            confirm: true
                            // Closing shows the touch was taken while Kodi, if it
                            // runs out of sight, takes its time to stop.
                            onActivated: bar.drawerOpen = false
                        }
                    }
                }
            }
        }
    }

    // A frosted pill. The press shows as the finger lands; the command runs
    // as it lifts, so a window that covers the Bar meanwhile, as TV does,
    // cancels the press instead of leaving it stuck.
    //
    // A button with confirm acts only on a second touch: the first arms it,
    // lights it and says so, and the arming lapses after a few seconds.
    component BarButton: Item {
        id: button
        property QtObject palette
        property int icon
        property string label
        property var command: []
        property bool lit: false
        property bool spinning: false
        property bool confirm: false
        property bool armed: false

        // After the command, if any, has started.
        signal activated()

        readonly property bool shownLit: lit || armed

        width: 188
        height: 60

        Process { id: run; command: button.command }

        Timer {
            interval: 4000
            running: button.armed
            onTriggered: button.armed = false
        }

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            // A press shows over a lit button too, so closing the Drawer or
            // confirming Restart answers the touch like any other.
            color: touch.pressed ? button.palette.pressed
                : button.shownLit ? button.palette.active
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
                    GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, button.shownLit && !touch.pressed ? 0.3 : button.palette.sheen) }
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
                color: button.shownLit && !touch.pressed ? button.palette.activeText : button.palette.text
                RotationAnimator on rotation {
                    running: button.spinning
                    from: 0; to: 360; duration: 900
                    loops: Animation.Infinite
                    onStopped: glyph.rotation = 0
                }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: button.armed ? "Touch again" : button.label
                font.pixelSize: 15
                font.weight: Font.Medium
                color: button.shownLit && !touch.pressed ? button.palette.activeText : button.palette.muted
            }
        }

        MouseArea {
            id: touch
            anchors.fill: parent
            onClicked: {
                if (button.confirm && !button.armed) {
                    button.armed = true
                    return
                }
                button.armed = false
                if (button.command.length > 0)
                    run.startDetached()
                button.activated()
            }
        }
    }
}
