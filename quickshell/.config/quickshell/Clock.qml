// Data e hora no centro da barra (calendário ao passar o mouse); vira OSD de volume e brilho por 1,2 s.
import QtQuick
import QtQuick.Controls.Basic as C
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

PanelWindow {
    id: win
    required property var modelData
    screen: modelData

    readonly property var monitor: Hyprland.monitorFor(screen)
    readonly property bool osd: Sys.osd && (monitor?.focused ?? true) // só no monitor em uso

    // Overlay: o OSD aparece até em tela cheia; a superfície tem tamanho fixo e só a caixa anima
    WlrLayershell.namespace: "relogio"
    WlrLayershell.layer: WlrLayer.Overlay
    exclusionMode: ExclusionMode.Ignore
    anchors.top: true
    margins.top: 8 // = gaps_out e margem da barra
    implicitWidth: 324 // par: centro em pixel inteiro
    implicitHeight: 24
    color: "transparent"
    visible: osd || !(monitor?.activeWorkspace?.hasFullscreen ?? false)
    mask: Region { item: box }

    SystemClock { id: clock; precision: SystemClock.Minutes }

    Box {
        id: box
        x: Math.round((win.width - width) / 2)
        width: Math.round(row.implicitWidth) + 18; height: 21
        border.color: win.osd && Sys.osdCritical ? Theme.crit : Theme.fg
        Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

        Item {
            anchors.fill: parent
            clip: true
            Row {
                id: row
                anchors.centerIn: parent
                spacing: 8
                Label {
                    text: win.osd ? Sys.osdText
                        : clock.date.toLocaleString(Qt.locale("pt_BR"), "ddd, dd MMM  HH:mm").replace(/\./g, "")
                    color: win.osd && Sys.osdCritical ? Theme.crit : Theme.fg
                }
                Meter {
                    visible: win.osd
                    anchors.verticalCenter: parent.verticalCenter
                    width: 100
                    value: Sys.osdValue / 100
                    fill: Sys.osdCritical ? Theme.crit : Theme.fg
                }
            }
        }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true }
    }

    // calendário ao passar o mouse no relógio
    PopupWindow {
        visible: area.containsMouse
        anchor.item: box
        anchor.rect.x: Math.round((box.width - 196) / 2)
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
