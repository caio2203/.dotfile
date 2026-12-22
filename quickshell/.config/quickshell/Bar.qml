// Barra em "ilhas": workspaces à esquerda; medidores (clique abre os controles) e relógio à direita.
import QtQuick
import QtQuick.Controls.Basic as C
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.UPower
import Quickshell.Wayland

PanelWindow {
    id: bar
    required property var modelData
    screen: modelData

    WlrLayershell.namespace: "barra"
    anchors { top: true; left: true; right: true }
    margins { top: 8; left: 8; right: 8 } // = gaps_out do Hyprland
    implicitHeight: 24 // caixa de 21 + sombra de 3
    color: "transparent"

    SystemClock { id: clock; precision: SystemClock.Minutes }

    Box {
        width: workspaces.width + 2; height: 21
        Row {
            id: workspaces
            x: 1; y: 1
            Repeater {
                model: Hyprland.workspaces.values.filter(w => w.id > 0 && w.monitor?.name === bar.screen.name).sort((a, b) => a.id - b.id)
                Rectangle {
                    id: ws
                    required property var modelData
                    width: name.implicitWidth + 14; height: 19
                    color: modelData.active ? Theme.fg : area.containsMouse ? Theme.line : Theme.bg
                    Label {
                        id: name
                        anchors.centerIn: parent
                        text: ws.modelData.name
                        color: ws.modelData.active ? Theme.bg : ws.modelData.urgent ? Theme.crit : Theme.fg
                    }
                    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: ws.modelData.activate() }
                }
            }
        }
    }

    Box {
        id: stats
        anchors.right: time.left
        anchors.rightMargin: 11
        width: row.implicitWidth + 26; height: 21
        color: statsArea.containsMouse ? Theme.line : Theme.bg

        component Stat: Label { property bool critical: false; color: critical ? Theme.crit : Theme.fg }
        Row {
            id: row
            anchors.centerIn: parent
            spacing: 10
            Stat { text: "RAM " + Sys.ramUsed.toFixed(1) + "G"; critical: Sys.ramFrac >= 0.9 }
            Stat { text: "CPU " + Sys.cpu + "%"; critical: Sys.cpu >= 90 }
            Stat { text: Sys.gpuText; critical: Sys.gpuCritical }
            Stat {
                readonly property var audio: Sys.sink?.audio ?? null
                text: !audio ? "SEM SOM" : audio.muted ? "MUDO" : "VOL " + Math.round(audio.volume * 100) + "%"
                critical: audio?.muted ?? false
            }
            Stat { text: Sys.wired ? "CABO" : Sys.wifi ? "WI-FI" : "SEM REDE"; critical: !Sys.wired && !Sys.wifi }
            Stat {
                readonly property var bat: UPower.displayDevice
                visible: bat?.isLaptopBattery ?? false
                text: "BAT " + Math.round((bat?.percentage ?? 0) * 100) + "%" + (UPower.onBattery ? "" : "+")
                critical: UPower.onBattery && (bat?.percentage ?? 1) <= 0.1
            }
        }
        MouseArea { id: statsArea; anchors.fill: parent; hoverEnabled: true; onClicked: Sys.controlsScreen = bar.screen }
    }

    Box {
        id: time
        anchors.right: parent.right
        anchors.rightMargin: 3
        width: date.implicitWidth + 18; height: 21
        Label {
            id: date
            anchors.centerIn: parent
            text: clock.date.toLocaleString(Qt.locale("pt_BR"), "ddd, dd MMM  HH:mm").replace(/\./g, "")
        }
        MouseArea { id: dateArea; anchors.fill: parent; hoverEnabled: true }
    }

    // calendário ao passar o mouse no relógio
    PopupWindow {
        visible: dateArea.containsMouse
        anchor.item: time
        anchor.rect.x: time.width - width + 3
        anchor.rect.y: 29
        implicitWidth: 199; implicitHeight: 173
        color: "transparent"
        Box {
            width: 196; height: 170
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 6
                text: clock.date.toLocaleString(Qt.locale("pt_BR"), "MMMM yyyy")
            }
            C.DayOfWeekRow {
                x: 8; y: 24
                width: 180; height: 18
                locale: Qt.locale("pt_BR")
                delegate: Label {
                    required property string narrowName
                    text: narrowName; color: Theme.dim
                    horizontalAlignment: Text.AlignHCenter
                }
            }
            C.MonthGrid {
                x: 8; y: 42
                width: 180; height: 122
                locale: Qt.locale("pt_BR")
                month: clock.date.getMonth(); year: clock.date.getFullYear()
                delegate: Rectangle {
                    required property var model
                    readonly property bool today: model.day === clock.date.getDate() && model.month === clock.date.getMonth()
                    color: today ? Theme.fg : Theme.bg
                    Label {
                        anchors.centerIn: parent
                        text: parent.model.day
                        color: parent.today ? Theme.bg : parent.model.month === clock.date.getMonth() ? Theme.fg : Theme.line
                    }
                }
            }
        }
    }
}
