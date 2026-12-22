// Notificações no canto superior direito. Clique executa a ação padrão; botão direito descarta.
// As que somem sozinhas continuam no histórico do painel de controles.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Notifications
import Quickshell.Wayland

PanelWindow {
    id: win
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0] ?? null
    WlrLayershell.namespace: "notificacoes"
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0
    anchors { top: true; right: true }
    margins { top: 8; right: 8 }
    implicitWidth: 323
    implicitHeight: Math.max(1, list.implicitHeight)
    color: "transparent"
    visible: Sys.popups.length > 0

    Column {
        id: list
        spacing: 8
        Repeater {
            model: ScriptModel { values: Sys.popups.slice(0, 5) }
            Item {
                id: item
                required property var modelData
                readonly property bool critical: modelData?.urgency === NotificationUrgency.Critical
                width: 323; height: box.height + 3
                Timer {
                    // pedido do app (em ms) ou 5 s; crítica só sai no clique
                    interval: item.modelData?.expireTimeout > 0 ? item.modelData.expireTimeout : 5000
                    running: !item.critical && !area.containsMouse
                    onTriggered: item.modelData.transient ? item.modelData.expire() : Sys.hidePopup(item.modelData)
                }
                Box {
                    id: box
                    width: 320; height: text.implicitHeight + 16
                    border.color: item.critical ? Theme.crit : Theme.fg
                    Column {
                        id: text
                        x: 10; y: 8
                        width: 300
                        spacing: 3
                        Label { width: 300; text: item.modelData?.summary ?? "" }
                        Label {
                            width: 300
                            visible: text !== ""
                            text: item.modelData?.body ?? ""
                            color: Theme.dim
                            wrapMode: Text.Wrap
                            maximumLineCount: 6
                        }
                    }
                    MouseArea {
                        id: area
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: mouse => {
                            const n = item.modelData;
                            const action = n.actions.find(a => a.identifier === "default");
                            if (mouse.button === Qt.LeftButton && action) action.invoke();
                            if (n?.tracked) n.dismiss();
                        }
                    }
                }
            }
        }
    }
}
