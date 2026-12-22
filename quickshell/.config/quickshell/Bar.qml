// Barra em "ilhas": workspaces à esquerda e medidores à direita (clique abre os controles).
// Música (Music.qml) e relógio (Clock.qml) são janelas próprias, desenhadas por cima.
import QtQuick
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

    // a caixa da música começa onde esta termina
    Binding { target: Sys; property: "workspacesWidth"; value: workspaces.width + 2; when: bar.screen === Sys.mainScreen }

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
        anchors.right: parent.right
        anchors.rightMargin: 3 // espaço da sombra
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
}
