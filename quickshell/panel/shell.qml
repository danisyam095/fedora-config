import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.Notifications
import Quickshell.Services.SystemTray
import Quickshell.Services.UPower
import Quickshell.Wayland
import Quickshell.Widgets

ShellRoot {
    id: root

    property var workspaces: []
    property string activeAppText: ""
    property string clockText: ""
    property string cpuText: "--"
    property string ramText: "--"
    property real previousCpuTotal: 0
    property real previousCpuIdle: 0
    property string wifiName: ""
    property bool wifiEnabled: true
    property string volumeText: "--"
    property bool volumeMuted: false
    property string micText: "--"
    property bool micMuted: false
    property real volumePercent: 0
    property real micPercent: 0
    property string brightnessText: "--"
    property bool bluetoothEnabled: false
    property bool bluetoothBlocked: false
    readonly property int panelIconSize: 16
    readonly property int panelItemSpacing: 8
    readonly property int panelHorizontalPadding: 6
    readonly property int centerPanelLeftPadding: 10
    readonly property int centerPanelRightPadding: 6
    readonly property int centerNotificationButtonWidth: 20
    readonly property int leftPanelRightPadding: 12
    readonly property int rightPanelLeftPadding: 12
    readonly property int batteryPercent:
        Math.max(0, Math.min(100, Math.round(UPower.displayDevice.percentage * 100)))
    property bool powerMenuOpen: false
    property bool powerConfirmation: false
    property string pendingPowerLabel: ""
    property string pendingPowerAction: ""
    property var powerCommand: []
    property var wifiCommand: []
    property var volumeCommand: []
    property var micCommand: []
    property var brightnessCommand: []
    property var bluetoothCommand: []
    property bool quickMenuOpen: false
    property bool notificationsOpen: false
    property bool islandExpanded: false
    property bool islandPinned: false
    property bool islandShowingNotification: false
    property string islandNotificationText: ""
    readonly property var islandPlayer: Mpris.players.values.find(player => player.canControl) || null
    property var powerOptions: [
        { label: "Log out", action: "logout" },
        { label: "Suspend", action: "suspend" },
        { label: "Restart", action: "restart" },
        { label: "Shut down", action: "shutdown" }
    ]

    function refreshWorkspaces() {
        if (!workspaceProcess.running)
            workspaceProcess.running = true
        if (!focusedWindowProcess.running)
            focusedWindowProcess.running = true
    }

    function refreshWifi() {
        if (!wifiProcess.running)
            wifiProcess.running = true
    }

    function refreshWifiRadio() {
        if (!wifiRadioProcess.running)
            wifiRadioProcess.running = true
    }

    function refreshVolume() {
        if (!volumeProcess.running)
            volumeProcess.running = true
    }

    function refreshMic() {
        if (!micProcess.running)
            micProcess.running = true
    }

    function refreshBrightness() {
        if (!brightnessProcess.running)
            brightnessProcess.running = true
    }

    function refreshBluetooth() {
        if (!bluetoothProcess.running)
            bluetoothProcess.running = true
    }

    function refreshCpu() {
        if (!cpuProcess.running)
            cpuProcess.running = true
    }

    function refreshMemory() {
        if (!memoryProcess.running)
            memoryProcess.running = true
    }

    function toggleWifi() {
        if (wifiToggleProcess.running)
            return

        wifiCommand = ["nmcli", "radio", "wifi", wifiEnabled ? "off" : "on"]
        wifiToggleProcess.running = true
    }

    function runVolumeCommand(command) {
        if (volumeControlProcess.running)
            return

        volumeCommand = command
        volumeControlProcess.running = true
    }

    function setVolumePercent(percent) {
        if (volumeControlProcess.running)
            return
        volumePercent = Math.max(0, Math.min(100, percent))
        volumeCommand = ["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", (volumePercent / 100).toFixed(2)]
        volumeControlProcess.running = true
    }

    function setMicPercent(percent) {
        if (micControlProcess.running)
            return
        micPercent = Math.max(0, Math.min(100, percent))
        micCommand = ["wpctl", "set-volume", "@DEFAULT_AUDIO_SOURCE@", (micPercent / 100).toFixed(2)]
        micControlProcess.running = true
    }

    function runMicMute() {
        if (micControlProcess.running)
            return
        micCommand = ["wpctl", "set-mute", "@DEFAULT_AUDIO_SOURCE@", "toggle"]
        micControlProcess.running = true
    }

    function runBrightnessCommand(command) {
        if (brightnessControlProcess.running)
            return

        brightnessCommand = command
        brightnessControlProcess.running = true
    }

    function toggleBluetooth() {
        if (bluetoothToggleProcess.running || bluetoothBlocked)
            return

        bluetoothCommand = ["bluetoothctl", "power", bluetoothEnabled ? "off" : "on"]
        bluetoothToggleProcess.running = true
    }

    function openPowerMenu() {
        quickMenuOpen = false
        notificationsOpen = false
        powerConfirmation = false
        powerMenuOpen = true
    }

    function batteryIcon() {
        const percentage = batteryPercent
        if (percentage >= 100)
            return "󰁹"
        if (percentage >= 90)
            return "󰂂"
        if (percentage >= 80)
            return "󰂁"
        if (percentage >= 70)
            return "󰂀"
        if (percentage >= 60)
            return "󰁿"
        if (percentage >= 50)
            return "󰁾"
        if (percentage >= 40)
            return "󰁽"
        if (percentage >= 30)
            return "󰁼"
        if (percentage >= 20)
            return "󰁻"
        if (percentage >= 10)
            return "󰁺"
        return "󰂃"
    }

    function batteryStatus() {
        const state = UPower.displayDevice.state
        if (state === UPowerDeviceState.Charging || state === UPowerDeviceState.PendingCharge)
            return "Mengisi daya"
        if (state === UPowerDeviceState.FullyCharged)
            return "Terisi penuh"
        if (state === UPowerDeviceState.Discharging || state === UPowerDeviceState.PendingDischarge)
            return "Menggunakan baterai"
        if (state === UPowerDeviceState.Empty)
            return "Baterai kosong"
        return "Status tidak diketahui"
    }

    function batteryTime(seconds) {
        if (seconds <= 0 || !isFinite(seconds))
            return ""

        const minutes = Math.round(seconds / 60)
        const hours = Math.floor(minutes / 60)
        const remainingMinutes = minutes % 60
        return hours > 0 ? hours + "j " + remainingMinutes + "m" : minutes + "m"
    }

    function batteryDetails() {
        const battery = UPower.displayDevice
        const charging = battery.state === UPowerDeviceState.Charging
            || battery.state === UPowerDeviceState.PendingCharge
        const seconds = charging ? battery.timeToFull : battery.timeToEmpty
        const estimate = batteryTime(seconds)
        const estimateText = estimate.length === 0 ? ""
            : charging ? " · penuh dalam " + estimate
            : " · sisa " + estimate
        return batteryPercent + "% · " + batteryStatus() + estimateText
    }

    function choosePowerAction(action, label) {
        pendingPowerAction = action
        pendingPowerLabel = label
        powerConfirmation = true
    }

    function runPowerAction() {
        if (powerActionProcess.running)
            return

        switch (pendingPowerAction) {
        case "logout":
            powerCommand = ["niri", "msg", "action", "quit"]
            break
        case "suspend":
            powerCommand = ["systemctl", "suspend"]
            break
        case "restart":
            powerCommand = ["systemctl", "reboot"]
            break
        case "shutdown":
            powerCommand = ["systemctl", "poweroff"]
            break
        default:
            console.error("Unknown power action:", pendingPowerAction)
            return
        }

        powerActionProcess.running = true
        powerMenuOpen = false
        powerConfirmation = false
    }

    Component.onCompleted: {
        refreshWorkspaces()
        refreshWifi()
        refreshWifiRadio()
        refreshVolume()
        refreshMic()
        refreshBrightness()
        refreshBluetooth()
        clockText = Qt.formatDateTime(new Date(), "ddd, d MMM  HH:mm")
    }

    PanelWindow {
        id: panel

        anchors {
            top: true
            left: true
            right: true
        }

        margins {
            top: 4
            left: 4
            right: 4
        }

        implicitHeight: 36
        exclusiveZone: 38
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "quickshell-panel"

        Rectangle {
            anchors.fill: parent
            color: "transparent"
            border.width: 0

            Rectangle {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: leftGroup.implicitWidth + root.panelHorizontalPadding
                    + root.leftPanelRightPadding
                height: dynamicIsland.height
                color: "#1a1b26"
                border.width: 1
                border.color: "#292e42"
            }

            Rectangle {
                id: dynamicIsland
                anchors.centerIn: parent
                width: root.islandExpanded
                    ? 340
                    : centerClock.implicitWidth + root.panelItemSpacing
                        + root.centerNotificationButtonWidth
                        + root.centerPanelLeftPadding + root.centerPanelRightPadding
                height: 32
                color: "#1a1b26"
                border.width: 1
                border.color: "#292e42"

                Behavior on width {
                    NumberAnimation { duration: 180 }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (root.islandPinned) {
                            root.islandPinned = false
                            root.islandExpanded = false
                            root.islandShowingNotification = false
                        } else {
                            root.islandPinned = true
                            root.islandExpanded = true
                            root.islandShowingNotification = false
                            islandCollapseTimer.stop()
                        }
                    }
                }

                Row {
                    anchors.left: parent.left
                    anchors.leftMargin: root.centerPanelLeftPadding
                    anchors.right: parent.right
                    anchors.rightMargin: root.centerPanelRightPadding
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    spacing: root.panelItemSpacing
                    visible: !root.islandExpanded && !root.islandShowingNotification

                    Text {
                        id: centerClock
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.clockText
                        color: "#c0caf5"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                    }

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: root.centerNotificationButtonWidth
                        height: 26
                        radius: 0
                        color: notificationButtonMouse.containsMouse || root.notificationsOpen
                            ? "#292e42" : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: notificationServer.trackedNotifications.values.length > 0
                                ? "󰂚" : "󰂜"
                            color: "#a9b1d6"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: root.panelIconSize
                        }

                        MouseArea {
                            id: notificationButtonMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                root.quickMenuOpen = false
                                root.powerMenuOpen = false
                                root.notificationsOpen = !root.notificationsOpen
                            }
                        }
                    }
                }

                Row {
                    anchors.fill: parent
                    anchors.leftMargin: root.centerPanelLeftPadding
                    anchors.rightMargin: root.centerPanelRightPadding
                    anchors.topMargin: 8
                    anchors.bottomMargin: 8
                    spacing: root.panelItemSpacing
                    visible: root.islandExpanded && root.islandShowingNotification

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "󰂚"
                        color: "#7aa2f7"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: root.panelIconSize
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.islandNotificationText
                        color: "#c0caf5"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                        elide: Text.ElideRight
                        width: parent.width - root.panelIconSize - root.panelItemSpacing
                    }
                }

                Row {
                    anchors.fill: parent
                    anchors.leftMargin: root.centerPanelLeftPadding
                    anchors.rightMargin: root.centerPanelRightPadding
                    anchors.topMargin: 8
                    anchors.bottomMargin: 8
                    spacing: root.panelItemSpacing
                    visible: root.islandExpanded && !root.islandShowingNotification

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.islandPlayer ? "󰎈" : "󰝚"
                        color: "#7aa2f7"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: root.panelIconSize
                    }

                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 168
                        spacing: 1

                        Text {
                            width: parent.width
                            text: root.islandPlayer ? root.islandPlayer.trackTitle : "Tidak ada media aktif"
                            color: "#c0caf5"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 10
                            elide: Text.ElideRight
                        }

                        Text {
                            width: parent.width
                            visible: root.islandPlayer !== null
                            text: root.islandPlayer
                                ? (root.islandPlayer.trackArtist.length > 0
                                    ? root.islandPlayer.trackArtist : root.islandPlayer.identity)
                                : ""
                            color: "#a9b1d6"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 9
                            elide: Text.ElideRight
                        }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "󰒮"
                        color: root.islandPlayer && root.islandPlayer.canGoPrevious
                            ? "#a9b1d6" : "#414868"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: root.panelIconSize
                        visible: root.islandPlayer !== null

                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -6
                            onClicked: {
                                if (root.islandPlayer && root.islandPlayer.canGoPrevious)
                                    root.islandPlayer.previous()
                            }
                        }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.islandPlayer && root.islandPlayer.isPlaying ? "󰏤" : "󰐊"
                        color: root.islandPlayer ? "#7aa2f7" : "#414868"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: root.panelIconSize
                        visible: root.islandPlayer !== null

                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -6
                            onClicked: {
                                if (root.islandPlayer)
                                    root.islandPlayer.togglePlaying()
                            }
                        }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "󰒭"
                        color: root.islandPlayer && root.islandPlayer.canGoNext
                            ? "#a9b1d6" : "#414868"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: root.panelIconSize
                        visible: root.islandPlayer !== null

                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -6
                            onClicked: {
                                if (root.islandPlayer && root.islandPlayer.canGoNext)
                                    root.islandPlayer.next()
                            }
                        }
                    }
                }

            }

            Rectangle {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: rightGroup.implicitWidth + root.rightPanelLeftPadding
                    + root.panelHorizontalPadding
                height: dynamicIsland.height
                color: "#1a1b26"
                border.width: 1
                border.color: "#292e42"
            }

            Row {
                id: leftGroup
                anchors.left: parent.left
                anchors.leftMargin: root.panelHorizontalPadding
                anchors.verticalCenter: parent.verticalCenter
                height: 26
                spacing: 16

                Text {
                    width: root.panelIconSize
                    height: parent.height
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: ""
                    color: "#7aa2f7"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: root.panelIconSize
                    font.bold: true
                }

                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    height: parent.height
                    spacing: root.panelItemSpacing

                    Repeater {
                        model: root.workspaces

                        delegate: Rectangle {
                            required property var modelData

                            width: modelData.is_focused ? 9 : 6
                            height: width
                            radius: width / 2
                            anchors.verticalCenter: parent.verticalCenter
                            color: modelData.is_focused ? "#7aa2f7"
                                : modelData.is_urgent ? "#f7768e"
                                : modelData.is_active ? "#a9b1d6"
                                : "#414868"

                            MouseArea {
                                anchors.fill: parent
                                onClicked: Quickshell.execDetached([
                                    "niri", "msg", "action", "focus-workspace",
                                    String(modelData.idx)
                                ])
                            }
                        }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: root.activeAppText.length > 0
                        text: "|"
                        color: "#414868"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                    }

                    Text {
                        width: 140
                        anchors.verticalCenter: parent.verticalCenter
                        visible: root.activeAppText.length > 0
                        text: root.activeAppText
                        color: "#a9b1d6"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                        elide: Text.ElideRight
                    }
                }
            }

            Row {
                id: rightGroup
                anchors.right: parent.right
                anchors.rightMargin: root.panelHorizontalPadding
                anchors.verticalCenter: parent.verticalCenter
                height: 26
                spacing: root.panelItemSpacing

                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: root.panelItemSpacing
                    visible: Mpris.players.count > 0

                    Repeater {
                        model: Mpris.players

                        delegate: Row {
                            required property var modelData

                            anchors.verticalCenter: parent.verticalCenter
                            spacing: root.panelItemSpacing
                            visible: modelData.canControl

                            Text {
                                width: 130
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.trackTitle.length > 0
                                    ? (modelData.trackArtist.length > 0
                                        ? modelData.trackArtist + " — " + modelData.trackTitle
                                        : modelData.trackTitle)
                                    : modelData.identity
                                color: "#a9b1d6"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 11
                                elide: Text.ElideRight
                            }

                            Text {
                                text: "󰒮"
                                color: modelData.canGoPrevious ? "#a9b1d6" : "#414868"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: root.panelIconSize
                                anchors.verticalCenter: parent.verticalCenter

                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: if (modelData.canGoPrevious) modelData.previous()
                                }
                            }

                            Text {
                                text: modelData.isPlaying ? "󰏤" : "󰐊"
                                color: "#7aa2f7"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: root.panelIconSize
                                anchors.verticalCenter: parent.verticalCenter

                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: modelData.togglePlaying()
                                }
                            }

                            Text {
                                text: "󰒭"
                                color: modelData.canGoNext ? "#a9b1d6" : "#414868"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: root.panelIconSize
                                anchors.verticalCenter: parent.verticalCenter

                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: if (modelData.canGoNext) modelData.next()
                                }
                            }
                        }
                    }
                }

                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    height: 26
                    spacing: root.panelItemSpacing

                    Repeater {
                        model: SystemTray.items

                        delegate: IconImage {
                            required property var modelData

                            width: root.panelIconSize
                            height: root.panelIconSize
                            anchors.verticalCenter: parent.verticalCenter
                            visible: modelData.status !== Status.Passive
                            source: Quickshell.iconPath(modelData.icon, "")

                            MouseArea {
                                anchors.fill: parent
                                acceptedButtons: Qt.LeftButton
                                onClicked: modelData.activate()
                            }
                        }
                    }
                }

                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4

                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: root.panelItemSpacing

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "󰻠"
                            color: "#7aa2f7"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: root.panelIconSize
                        }

                        Text {
                            width: 28
                            anchors.verticalCenter: parent.verticalCenter
                            horizontalAlignment: Text.AlignLeft
                            text: root.cpuText
                            color: "#a9b1d6"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 11
                        }
                    }

                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: root.panelItemSpacing

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "󰍛"
                            color: "#bb9af7"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: root.panelIconSize
                        }

                        Text {
                            width: 28
                            anchors.verticalCenter: parent.verticalCenter
                            horizontalAlignment: Text.AlignLeft
                            text: root.ramText
                            color: "#a9b1d6"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 11
                        }
                    }
                }

                Rectangle {
                    id: quickStatusButton
                    anchors.verticalCenter: parent.verticalCenter
                    width: quickStatusContents.implicitWidth + root.panelHorizontalPadding * 2
                    height: 30
                    radius: 0
                    color: quickStatusMouse.containsMouse || root.quickMenuOpen
                        ? "#292e42" : "transparent"

                    Row {
                        id: quickStatusContents
                        anchors.centerIn: parent
                        spacing: root.panelItemSpacing

                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: root.panelItemSpacing

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.wifiEnabled
                                    ? (root.wifiName.length > 0 ? "󰤨" : "󰤭") : "󰤮"
                                color: root.wifiEnabled && root.wifiName.length > 0
                                    ? "#7dcfff" : "#f7768e"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: root.panelIconSize
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.wifiName.length > 0 ? root.wifiName : "Wi-Fi"
                                color: "#a9b1d6"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 11
                                elide: Text.ElideRight
                                width: Math.min(160, implicitWidth)
                            }
                        }

                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: root.panelItemSpacing

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.volumeMuted ? "󰝟" : "󰕾"
                                color: root.volumeMuted ? "#f7768e" : "#a9b1d6"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: root.panelIconSize
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.volumeMuted ? "muted" : root.volumeText
                                color: root.volumeMuted ? "#f7768e" : "#a9b1d6"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 11
                            }
                        }

                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: root.panelItemSpacing

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "󰃠"
                                color: "#e0af68"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: root.panelIconSize
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.brightnessText
                                color: "#a9b1d6"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 11
                            }
                        }

                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: UPower.displayDevice.isPresent
                            spacing: root.panelItemSpacing

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.batteryIcon()
                                color: root.batteryPercent <= 20 ? "#f7768e"
                                    : UPower.displayDevice.state === UPowerDeviceState.Charging
                                        || UPower.displayDevice.state === UPowerDeviceState.PendingCharge
                                        || UPower.displayDevice.state === UPowerDeviceState.FullyCharged
                                        ? "#9ece6a" : "#a9b1d6"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: root.panelIconSize
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.batteryPercent + "%"
                                color: root.batteryPercent <= 20 ? "#f7768e" : "#a9b1d6"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 11
                            }
                        }
                    }

                    MouseArea {
                        id: quickStatusMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            root.notificationsOpen = false
                            root.powerMenuOpen = false
                            root.quickMenuOpen = !root.quickMenuOpen
                        }
                    }
                }

            }
        }
    }

    PanelWindow {
        id: quickMenu

        visible: false
        anchors {
            top: true
            right: true
        }
        margins {
            top: 4
            right: 6
        }
        implicitWidth: 300
        implicitHeight: quickMenuContent.implicitHeight + 28
        exclusiveZone: 0
        color: "transparent"
        focusable: root.quickMenuOpen
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "quickshell-quick-menu"
        WlrLayershell.keyboardFocus: root.quickMenuOpen
            ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        Rectangle {
            anchors.fill: parent
            color: "#1a1b26"
            radius: 0
            border.width: 1
            border.color: "#414868"

            Column {
                id: quickMenuContent
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                anchors.topMargin: 16
                anchors.bottomMargin: 12
                spacing: 10

                Text {
                    text: "Quick settings"
                    color: "#7aa2f7"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 13
                    font.bold: true
                }

                Row {
                    width: parent.width
                    height: 28
                    spacing: 8
                    visible: UPower.displayDevice.isPresent

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.batteryIcon()
                        color: root.batteryPercent <= 20 ? "#f7768e" : "#9ece6a"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: root.panelIconSize
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.batteryDetails()
                        color: "#c0caf5"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                        elide: Text.ElideRight
                        width: parent.width - 30
                    }
                }

                Row {
                    width: parent.width
                    height: 32
                    spacing: 8

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.wifiEnabled
                            ? (root.wifiName.length > 0 ? "󰤨" : "󰤭") : "󰤮"
                        color: root.wifiEnabled && root.wifiName.length > 0
                            ? "#7dcfff" : "#f7768e"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: root.panelIconSize
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.wifiName.length > 0 ? root.wifiName : "Tidak terhubung"
                        color: "#c0caf5"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                        elide: Text.ElideRight
                        width: parent.width - 115
                    }

                    Rectangle {
                        width: 76
                        height: 28
                        radius: 0
                        color: wifiToggleMouse.containsMouse ? "#414868" : "#292e42"

                        Text {
                            anchors.centerIn: parent
                            text: root.wifiEnabled ? "Matikan" : "Nyalakan"
                            color: "#c0caf5"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 10
                        }

                        MouseArea {
                            id: wifiToggleMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: root.toggleWifi()
                        }
                    }
                }

                Row {
                    width: parent.width
                    height: 32
                    spacing: 8

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "󰃠"
                        color: "#e0af68"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: root.panelIconSize
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Kecerahan " + root.brightnessText
                        color: "#c0caf5"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                        width: parent.width - 104
                    }

                    Repeater {
                        model: [
                            { label: "−", command: ["brightnessctl", "--class=backlight", "set", "5%-"] },
                            { label: "+", command: ["brightnessctl", "--class=backlight", "set", "5%+"] }
                        ]

                        delegate: Rectangle {
                            required property var modelData
                            width: 28
                            height: 28
                            radius: 0
                            color: brightnessControlMouse.containsMouse ? "#414868" : "#292e42"

                            Text {
                                anchors.centerIn: parent
                                text: modelData.label
                                color: "#c0caf5"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 12
                            }

                            MouseArea {
                                id: brightnessControlMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: root.runBrightnessCommand(modelData.command)
                            }
                        }
                    }
                }

                Row {
                    width: parent.width
                    height: 32
                    spacing: 8

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "󰂯"
                        color: root.bluetoothEnabled ? "#7aa2f7" : "#414868"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: root.panelIconSize
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.bluetoothBlocked ? "Bluetooth diblokir"
                            : root.bluetoothEnabled ? "Bluetooth aktif" : "Bluetooth mati"
                        color: "#c0caf5"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                        width: parent.width - 108
                        elide: Text.ElideRight
                    }

                    Rectangle {
                        width: 76
                        height: 28
                        radius: 0
                        color: bluetoothToggleMouse.containsMouse && !root.bluetoothBlocked
                            ? "#414868" : "#292e42"
                        opacity: root.bluetoothBlocked ? 0.6 : 1

                        Text {
                            anchors.centerIn: parent
                            text: root.bluetoothBlocked ? "Diblokir"
                                : root.bluetoothEnabled ? "Matikan" : "Nyalakan"
                            color: "#c0caf5"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 10
                        }

                        MouseArea {
                            id: bluetoothToggleMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: !root.bluetoothBlocked
                            onClicked: root.toggleBluetooth()
                        }
                    }
                }

                Row {
                    width: parent.width
                    height: 32
                    spacing: 8

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.volumeMuted ? "󰝟" : "󰕾"
                        color: root.volumeMuted ? "#f7768e" : "#a9b1d6"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: root.panelIconSize
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.volumeMuted ? "Senyap" : "Volume " + root.volumeText
                        color: "#c0caf5"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                        width: parent.width - 150
                    }

                    Repeater {
                        model: [
                            { label: "−", command: ["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", "5%-"] },
                            { label: root.volumeMuted ? "󰕾" : "󰝟", command: ["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"] },
                            { label: "+", command: ["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", "5%+"] }
                        ]

                        delegate: Rectangle {
                            required property var modelData
                            width: 28
                            height: 28
                            radius: 0
                            color: volumeControlMouse.containsMouse ? "#414868" : "#292e42"

                            Text {
                                anchors.centerIn: parent
                                text: modelData.label
                                color: "#c0caf5"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 12
                            }

                            MouseArea {
                                id: volumeControlMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: root.runVolumeCommand(modelData.command)
                            }
                        }
                    }

                }

                Row {
                    width: parent.width
                    height: 32
                    spacing: 8

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "󰐥"
                        color: "#f7768e"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: root.panelIconSize
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Power"
                        color: "#c0caf5"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                        width: parent.width - 108
                    }

                    Rectangle {
                        width: 76
                        height: 28
                        radius: 0
                        color: openPowerMenuMouse.containsMouse ? "#414868" : "#292e42"

                        Text {
                            anchors.centerIn: parent
                            text: "Opsi"
                            color: "#c0caf5"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 10
                        }

                        MouseArea {
                            id: openPowerMenuMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: root.openPowerMenu()
                        }
                    }
                }
            }
        }
    }

    PanelWindow {
        id: quickAccessMenu

        visible: root.quickMenuOpen
        anchors {
            top: true
            right: true
        }
        margins {
            top: 52
            right: 14
        }
        implicitWidth: 420
        implicitHeight: 620
        exclusiveZone: 0
        color: "transparent"
        focusable: root.quickMenuOpen
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "quickshell-quick-access"
        WlrLayershell.keyboardFocus: root.quickMenuOpen
            ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        Rectangle {
            anchors.fill: parent
            color: "#1a1b26"
            radius: 0
            border.width: 1
            border.color: "#414868"

            Column {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 10

                Row {
                    width: parent.width
                    height: 40

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "󰁹 " + root.batteryPercent + "%"
                        color: "#f2f5f5"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 17
                    }

                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        x: parent.width - implicitWidth
                        spacing: 6

                        Repeater {
                            model: [
                                { icon: "󰌾", action: "lock" },
                                { icon: "󰐥", action: "power" }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                width: 36
                                height: 36
                                radius: 0
                                color: "#292e42"

                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.icon
                                    color: "#f2f5f5"
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 19
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: {
                                        if (modelData.action === "power")
                                            root.openPowerMenu()
                                        else if (modelData.action === "lock")
                                            Quickshell.execDetached(["loginctl", "lock-session"])
                                    }
                                }
                            }
                        }
                    }
                }

                Column {
                    width: parent.width
                    spacing: 4

                    Text {
                        text: "Analog Output / Amplifier - Built-in Audio"
                        color: "#eef4f4"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 12
                    }

                    Row {
                        width: parent.width
                        height: 30
                        spacing: 10

                        Text {
                            text: root.volumeMuted ? "󰝟" : "󰕾"
                            color: "#f2f5f5"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 17
                            anchors.verticalCenter: parent.verticalCenter
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.runVolumeCommand(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"])
                            }
                        }

                        Rectangle {
                            width: parent.width - 62
                            height: 6
                            radius: 0
                            color: "#414868"
                            anchors.verticalCenter: parent.verticalCenter

                            Rectangle {
                                width: parent.width * root.volumePercent / 100
                                height: parent.height
                                radius: parent.radius
                                color: "#7aa2f7"
                            }

                            Rectangle {
                                x: Math.max(0, Math.min(parent.width - 12, parent.width * root.volumePercent / 100 - 6))
                                width: 12
                                height: 12
                                radius: 0
                                anchors.verticalCenter: parent.verticalCenter
                                color: "#c0caf5"
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onPressed: mouse => root.setVolumePercent(mouse.x / width * 100)
                                onPositionChanged: mouse => {
                                    if (pressed)
                                        root.setVolumePercent(mouse.x / width * 100)
                                }
                            }
                        }
                        Text {
                            text: ">"
                            color: "#f2f5f5"
                            font.pixelSize: 18
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    Text {
                        text: "Microphone / Microphone 1 - Built-in Audio"
                        color: "#eef4f4"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 12
                    }

                    Row {
                        width: parent.width
                        height: 30
                        spacing: 10

                        Text {
                            text: "󰍬"
                            color: root.micMuted ? "#f7768e" : "#f2f5f5"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 17
                            anchors.verticalCenter: parent.verticalCenter
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.runMicMute()
                            }
                        }

                        Rectangle {
                            width: parent.width - 62
                            height: 6
                            radius: 0
                            color: "#414868"
                            anchors.verticalCenter: parent.verticalCenter

                            Rectangle {
                                width: parent.width * root.micPercent / 100
                                height: parent.height
                                radius: parent.radius
                                color: "#7aa2f7"
                            }

                            Rectangle {
                                x: Math.max(0, Math.min(parent.width - 12, parent.width * root.micPercent / 100 - 6))
                                width: 12
                                height: 12
                                radius: 0
                                anchors.verticalCenter: parent.verticalCenter
                                color: "#c0caf5"
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onPressed: mouse => root.setMicPercent(mouse.x / width * 100)
                                onPositionChanged: mouse => {
                                    if (pressed)
                                        root.setMicPercent(mouse.x / width * 100)
                                }
                            }
                        }
                        Text {
                            text: ">"
                            color: "#f2f5f5"
                            font.pixelSize: 18
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                }

                Grid {
                    width: parent.width
                    columns: 2
                    columnSpacing: 12
                    rowSpacing: 6

                    Repeater {
                        model: [
                            { icon: "󰤨", label: root.wifiEnabled ? "Wi-Fi" : "Wi-Fi Off", action: "wifi", active: root.wifiEnabled },
                            { icon: "󰂯", label: root.bluetoothEnabled ? "Bluetooth" : "Bluetooth Off", action: "bluetooth", active: root.bluetoothEnabled },
                            { icon: "󰃠", label: "Brightness " + root.brightnessText, action: "brightness", active: false },
                            { icon: "󰕾", label: root.volumeMuted ? "Unmute" : "Mute", action: "mute", active: false }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            width: (quickAccessMenu.width - 44 - 6) / 2
                            height: 38
                            radius: 0
                            color: modelData.active ? "#292e42" : "#24283b"

                            Row {
                                anchors.left: parent.left
                                anchors.leftMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 8
                                Text {
                                    text: modelData.icon
                                    color: modelData.active ? "#7aa2f7" : "#a9b1d6"
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 17
                                }
                                Text {
                                    text: modelData.label
                                    color: "#c0caf5"
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 12
                                }
                            }

                            Text {
                                anchors.right: parent.right
                                anchors.rightMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                visible: modelData.active
                                text: ">"
                                color: "#7aa2f7"
                                font.pixelSize: 17
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (modelData.action === "wifi")
                                        root.toggleWifi()
                                    else if (modelData.action === "bluetooth")
                                        root.toggleBluetooth()
                                    else if (modelData.action === "brightness")
                                        root.runBrightnessCommand(["brightnessctl", "--class=backlight", "set", "5%+"])
                                    else if (modelData.action === "mute")
                                        root.runVolumeCommand(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"])
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    width: parent.width
                    height: 56
                    radius: 0
                    color: "#24283b"

                    Row {
                        anchors.left: parent.left
                        anchors.leftMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 18

                        Rectangle {
                            width: 40
                            height: 40
                            radius: 0
                            color: "#414868"
                            Text {
                                anchors.centerIn: parent
                                text: "♫"
                                color: "#c0caf5"
                                font.pixelSize: 22
                            }
                        }

                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 4
                            Text {
                                text: root.islandPlayer ? root.islandPlayer.trackTitle : "Tidak ada media aktif"
                                color: "#c0caf5"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 12
                                width: 180
                                elide: Text.ElideRight
                            }
                            Text {
                                text: root.islandPlayer ? root.islandPlayer.trackArtist : ""
                                color: "#aab8bf"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 11
                                width: 180
                                elide: Text.ElideRight
                            }
                        }
                    }

                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        x: parent.width - implicitWidth - 10
                        spacing: 10
                        visible: root.islandPlayer !== null
                        Text {
                            text: "󰒮"
                            color: "#f2f5f5"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 17
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: if (root.islandPlayer) root.islandPlayer.previous()
                            }
                        }
                        Text {
                            text: root.islandPlayer && root.islandPlayer.isPlaying ? "󰏤" : "󰐊"
                            color: "#f2f5f5"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 17
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: if (root.islandPlayer) root.islandPlayer.togglePlaying()
                            }
                        }
                        Text {
                            text: "󰒭"
                            color: "#f2f5f5"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 17
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: if (root.islandPlayer) root.islandPlayer.next()
                            }
                        }
                    }
                }

                Row {
                    width: parent.width
                    height: 24
                    Text {
                        text: "Notifications"
                        color: "#c0caf5"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 14
                        font.bold: true
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text {
                        x: parent.width - implicitWidth
                        text: "󰆴  Clear"
                        color: "#a9b1d6"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 12
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: notificationServer.trackedNotifications.values
                                .slice().forEach(notification => notification.dismiss())
                        }
                    }
                }

                Column {
                    width: parent.width
                    spacing: 6
                    Repeater {
                        model: notificationServer.trackedNotifications.values.slice(-2).reverse()
                        delegate: Rectangle {
                            required property var modelData
                            width: parent.width
                            height: 54
                            radius: 0
                            color: "#24283b"

                            Row {
                                anchors.left: parent.left
                                anchors.leftMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 8
                                Text {
                                    text: "ⓘ"
                                    color: "#a9b1d6"
                                    font.pixelSize: 22
                                }
                                Text {
                                    text: modelData.appName.length > 0
                                        ? modelData.appName + " - " + modelData.summary
                                        : modelData.summary
                                    color: "#c0caf5"
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 11
                                    width: 238
                                    elide: Text.ElideRight
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                x: parent.width - implicitWidth - 10
                                text: "Just now"
                                color: "#565f89"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 10
                            }
                        }
                    }
                }
            }
        }
    }

    PanelWindow {
        id: notificationsMenu

        visible: root.notificationsOpen
        anchors {
            top: true
            right: true
        }
        margins {
            top: 46
            right: 6
        }
        implicitWidth: 320
        implicitHeight: 360
        exclusiveZone: 0
        color: "transparent"
        focusable: root.notificationsOpen
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "quickshell-notifications"
        WlrLayershell.keyboardFocus: root.notificationsOpen
            ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        Rectangle {
            anchors.fill: parent
            color: "#f21a1b26"
            radius: 0
            border.width: 1
            border.color: "#414868"

            Column {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 8

                Row {
                    width: parent.width
                    height: 24
                    spacing: 8

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Notifikasi (" + notificationServer.trackedNotifications.values.length + ")"
                        color: "#7aa2f7"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 12
                        font.bold: true
                        width: parent.width - 70
                    }

                    Rectangle {
                        width: 62
                        height: 24
                        radius: 0
                        color: clearNotificationsMouse.containsMouse ? "#414868" : "#292e42"
                        visible: notificationServer.trackedNotifications.values.length > 0

                        Text {
                            anchors.centerIn: parent
                            text: "Hapus"
                            color: "#c0caf5"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 10
                        }

                        MouseArea {
                            id: clearNotificationsMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: notificationServer.trackedNotifications.values
                                .slice().forEach(notification => notification.dismiss())
                        }
                    }
                }

                Text {
                    visible: notificationServer.trackedNotifications.values.length === 0
                    text: "Tidak ada notifikasi"
                    color: "#a9b1d6"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 11
                    height: 40
                    verticalAlignment: Text.AlignVCenter
                }

                Column {
                    width: parent.width
                    spacing: 6

                    Repeater {
                        model: notificationServer.trackedNotifications.values.slice(-5).reverse()

                        delegate: Rectangle {
                            required property var modelData

                            width: parent.width
                            height: 52
                            radius: 0
                            color: "#24283b"

                            Column {
                                anchors.left: parent.left
                                anchors.leftMargin: 9
                                anchors.right: dismissNotification.left
                                anchors.rightMargin: 6
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 2

                                Text {
                                    width: parent.width
                                    text: modelData.appName.length > 0
                                        ? modelData.appName + ": " + modelData.summary
                                        : modelData.summary
                                    color: "#c0caf5"
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 10
                                    elide: Text.ElideRight
                                }

                                Text {
                                    width: parent.width
                                    text: modelData.body
                                    color: "#a9b1d6"
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 9
                                    elide: Text.ElideRight
                                    textFormat: Text.PlainText
                                }
                            }

                            Text {
                                id: dismissNotification
                                anchors.right: parent.right
                                anchors.rightMargin: 8
                                anchors.verticalCenter: parent.verticalCenter
                                text: "󰅖"
                                color: "#a9b1d6"
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 14

                                MouseArea {
                                    anchors.fill: parent
                                    anchors.margins: -6
                                    onClicked: modelData.dismiss()
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    PanelWindow {
        id: powerMenu

        visible: root.powerMenuOpen
        anchors {
            top: true
            right: true
        }
        margins {
            top: 6
            right: 6
        }
        implicitWidth: 210
        implicitHeight: root.powerConfirmation ? 124 : 196
        exclusiveZone: 0
        color: "transparent"
        focusable: root.powerMenuOpen
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "quickshell-power-menu"
        WlrLayershell.keyboardFocus: root.powerMenuOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        Rectangle {
            anchors.fill: parent
            color: "#f21a1b26"
            radius: 0
            border.width: 1
            border.color: "#414868"

            Column {
                anchors.fill: parent
                anchors.margins: 10
                spacing: 4
                visible: !root.powerConfirmation

                Row {
                    width: parent.width
                    height: 22
                    spacing: 8

                    Text {
                        width: parent.width - 30
                        text: "Power"
                        color: "#7aa2f7"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 12
                        font.bold: true
                        verticalAlignment: Text.AlignVCenter
                    }

                    Rectangle {
                        width: 22
                        height: 22
                        radius: 0
                        color: closePowerMenuMouse.containsMouse ? "#414868" : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: "󰅖"
                            color: "#a9b1d6"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 12
                        }

                        MouseArea {
                            id: closePowerMenuMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                root.powerMenuOpen = false
                                root.powerConfirmation = false
                            }
                        }
                    }
                }

                Repeater {
                    model: root.powerOptions

                    delegate: Rectangle {
                        required property var modelData

                        width: parent.width
                        height: 32
                        radius: 0
                        color: powerOptionMouse.containsMouse ? "#292e42" : "transparent"

                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.label
                            color: "#c0caf5"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 12
                        }

                        MouseArea {
                            id: powerOptionMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: root.choosePowerAction(modelData.action, modelData.label)
                        }
                    }
                }
            }

            Column {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 10
                visible: root.powerConfirmation

                Text {
                    width: parent.width
                    text: "Confirm " + root.pendingPowerLabel + "?"
                    color: "#c0caf5"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 12
                    wrapMode: Text.WordWrap
                }

                Row {
                    spacing: 8
                    anchors.right: parent.right

                    Rectangle {
                        width: 76
                        height: 30
                        radius: 0
                        color: cancelPowerMouse.containsMouse ? "#292e42" : "#24283b"

                        Text {
                            anchors.centerIn: parent
                            text: "Cancel"
                            color: "#a9b1d6"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 11
                        }

                        MouseArea {
                            id: cancelPowerMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: root.powerConfirmation = false
                        }
                    }

                    Rectangle {
                        width: 76
                        height: 30
                        radius: 0
                        color: confirmPowerMouse.containsMouse ? "#d95770" : "#f7768e"

                        Text {
                            anchors.centerIn: parent
                            text: "Confirm"
                            color: "#1a1b26"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 11
                            font.bold: true
                        }

                        MouseArea {
                            id: confirmPowerMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: root.runPowerAction()
                        }
                    }
                }
            }
        }
    }

    NotificationServer {
        id: notificationServer
        onNotification: {
            notification.tracked = true
            root.islandNotificationText = notification.summary.length > 0
                ? notification.summary : notification.body
            root.islandShowingNotification = true
            root.islandExpanded = true
            root.islandPinned = false
            islandCollapseTimer.restart()
        }
    }

    Process {
        id: workspaceProcess
        command: ["niri", "msg", "-j", "workspaces"]

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.workspaces = JSON.parse(text)
                } catch (error) {
                    console.error("Could not read Niri workspaces:", error)
                }
            }
        }
    }

    Process {
        id: focusedWindowProcess
        command: ["niri", "msg", "-j", "focused-window"]

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const focusedWindow = JSON.parse(text)
                    root.activeAppText = focusedWindow
                        ? focusedWindow.title || focusedWindow.app_id || "" : ""
                } catch (error) {
                    console.error("Could not read focused Niri window:", error)
                }
            }
        }

        onExited: function(exitCode) {
            if (exitCode !== 0)
                console.error("Could not read focused Niri window (niri exit code", exitCode, ")")
        }
    }

    Process {
        id: wifiProcess
        command: ["nmcli", "-t", "-f", "ACTIVE,SSID", "dev", "wifi"]

        stdout: StdioCollector {
            onStreamFinished: {
                const activeLine = text.split("\n").find(line => line.startsWith("yes:"))
                root.wifiName = activeLine ? activeLine.slice(4) : ""
            }
        }

        onExited: function(exitCode) {
            if (exitCode !== 0)
                console.error("Could not read Wi-Fi status (nmcli exit code", exitCode, ")")
        }
    }

    Process {
        id: wifiRadioProcess
        command: ["nmcli", "-t", "-f", "WIFI", "general"]

        stdout: StdioCollector {
            onStreamFinished: root.wifiEnabled = text.trim() === "enabled"
        }

        onExited: function(exitCode) {
            if (exitCode !== 0)
                console.error("Could not read Wi-Fi radio state (nmcli exit code", exitCode, ")")
        }
    }

    Process {
        id: wifiToggleProcess
        command: root.wifiCommand

        onExited: function(exitCode) {
            if (exitCode !== 0)
                console.error("Could not toggle Wi-Fi (nmcli exit code", exitCode, ")")
            root.refreshWifiRadio()
            root.refreshWifi()
        }
    }

    Process {
        id: bluetoothProcess
        command: ["bluetoothctl", "show"]

        stdout: StdioCollector {
            onStreamFinished: {
                const poweredMatch = text.match(/^\s*Powered:\s+(yes|no)\s*$/m)
                if (!poweredMatch) {
                    console.error("Could not parse Bluetooth power state")
                    return
                }

                const powerStateMatch = text.match(/^\s*PowerState:\s+(\S+)\s*$/m)
                root.bluetoothEnabled = poweredMatch[1] === "yes"
                root.bluetoothBlocked = powerStateMatch
                    ? powerStateMatch[1].includes("blocked") : false
            }
        }

        onExited: function(exitCode) {
            if (exitCode !== 0)
                console.error("Could not read Bluetooth status (bluetoothctl exit code", exitCode, ")")
        }
    }

    Process {
        id: bluetoothToggleProcess
        command: root.bluetoothCommand

        onExited: function(exitCode) {
            if (exitCode !== 0)
                console.error("Could not toggle Bluetooth (bluetoothctl exit code", exitCode, ")")
            root.refreshBluetooth()
        }
    }

    Process {
        id: volumeControlProcess
        command: root.volumeCommand

        onExited: function(exitCode) {
            if (exitCode !== 0)
                console.error("Could not change volume (wpctl exit code", exitCode, ")")
            root.refreshVolume()
        }
    }

    Process {
        id: volumeProcess
        command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"]

        stdout: StdioCollector {
            onStreamFinished: {
                const match = text.match(/Volume:\s*(\d+(?:\.\d+)?)/)
                if (match) {
                    root.volumePercent = Math.round(Number(match[1]) * 100)
                    root.volumeText = root.volumePercent + "%"
                }
                root.volumeMuted = text.includes("[MUTED]")
            }
        }

        onExited: function(exitCode) {
            if (exitCode !== 0)
                console.error("Could not read volume status (wpctl exit code", exitCode, ")")
        }
    }

    Process {
        id: micControlProcess
        command: root.micCommand

        onExited: function(exitCode) {
            if (exitCode !== 0)
                console.error("Could not change microphone (wpctl exit code", exitCode, ")")
            root.refreshMic()
        }
    }

    Process {
        id: micProcess
        command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SOURCE@"]

        stdout: StdioCollector {
            onStreamFinished: {
                const match = text.match(/Volume:\s*(\d+(?:\.\d+)?)/)
                if (match) {
                    root.micPercent = Math.round(Number(match[1]) * 100)
                    root.micText = root.micPercent + "%"
                }
                root.micMuted = text.includes("[MUTED]")
            }
        }

        onExited: function(exitCode) {
            if (exitCode !== 0)
                console.error("Could not read microphone status (wpctl exit code", exitCode, ")")
        }
    }

    Process {
        id: brightnessControlProcess
        command: root.brightnessCommand

        onExited: function(exitCode) {
            if (exitCode !== 0)
                console.error("Could not change brightness (brightnessctl exit code", exitCode, ")")
            root.refreshBrightness()
        }
    }

    Process {
        id: brightnessProcess
        command: ["brightnessctl", "-m"]

        stdout: StdioCollector {
            onStreamFinished: {
                const match = text.match(/^[^,]+,backlight,\d+,(\d+)%/m)
                if (!match) {
                    console.error("Could not parse brightness status from brightnessctl")
                    return
                }
                root.brightnessText = match[1] + "%"
            }
        }

        onExited: function(exitCode) {
            if (exitCode !== 0)
                console.error("Could not read brightness status (brightnessctl exit code", exitCode, ")")
        }
    }

    Process {
        id: cpuProcess
        command: ["cat", "/proc/stat"]

        stdout: StdioCollector {
            onStreamFinished: {
                const cpuLine = text.match(/^cpu\s+([\d\s]+)/m)
                if (!cpuLine)
                    return

                const counters = cpuLine[1].trim().split(/\s+/).map(Number)
                const total = counters.reduce((sum, value) => sum + value, 0)
                const idle = counters[3] + (counters[4] || 0)
                if (root.previousCpuTotal > 0) {
                    const totalDelta = total - root.previousCpuTotal
                    const idleDelta = idle - root.previousCpuIdle
                    if (totalDelta > 0)
                        root.cpuText = Math.round((1 - idleDelta / totalDelta) * 100) + "%"
                }
                root.previousCpuTotal = total
                root.previousCpuIdle = idle
            }
        }

        onExited: function(exitCode) {
            if (exitCode !== 0)
                console.error("Could not read CPU status (proc exit code", exitCode, ")")
        }
    }

    Process {
        id: memoryProcess
        command: ["cat", "/proc/meminfo"]

        stdout: StdioCollector {
            onStreamFinished: {
                const totalMatch = text.match(/^MemTotal:\s+(\d+)/m)
                const availableMatch = text.match(/^MemAvailable:\s+(\d+)/m)
                if (!totalMatch || !availableMatch) {
                    console.error("Could not parse memory status from /proc/meminfo")
                    return
                }

                const total = Number(totalMatch[1])
                const available = Number(availableMatch[1])
                if (total > 0)
                    root.ramText = Math.round((total - available) / total * 100) + "%"
            }
        }

        onExited: function(exitCode) {
            if (exitCode !== 0)
                console.error("Could not read memory status (proc exit code", exitCode, ")")
        }
    }

    Process {
        id: powerActionProcess
        command: root.powerCommand

        onExited: function(exitCode) {
            if (exitCode !== 0)
                console.error("Power action failed (exit code", exitCode, ")")
        }
    }

    IpcHandler {
        target: "panel"

        function refreshVolume() {
            root.refreshVolume()
        }

        function refreshBrightness() {
            root.refreshBrightness()
        }
    }

    Timer {
        interval: 60_000
        repeat: true
        running: true
        onTriggered: root.clockText = Qt.formatDateTime(new Date(), "ddd, d MMM  HH:mm")
    }

    Timer {
        id: islandCollapseTimer
        interval: 5_000
        onTriggered: {
            if (!root.islandPinned) {
                root.islandShowingNotification = false
                root.islandExpanded = false
            }
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: true
        onTriggered: root.refreshWorkspaces()
    }

    Timer {
        interval: 5_000
        repeat: true
        running: true
        onTriggered: {
            root.refreshWifi()
            root.refreshWifiRadio()
        }
    }

    Timer {
        interval: 10_000
        repeat: true
        running: true
        onTriggered: root.refreshBluetooth()
    }

    Timer {
        interval: 5_000
        repeat: true
        running: true
        onTriggered: {
            root.refreshVolume()
            root.refreshMic()
        }
    }

    Timer {
        interval: 5_000
        repeat: true
        running: true
        onTriggered: root.refreshBrightness()
    }

    Timer {
        interval: 1_000
        repeat: true
        running: true
        onTriggered: {
            root.refreshCpu()
            root.refreshMemory()
        }
    }
}
