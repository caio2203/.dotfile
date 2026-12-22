// Pedido de senha de administrador (pkexec e apps gráficos). Esc ou Cancelar recusa.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Polkit
import Quickshell.Wayland

PanelWindow {
    id: win
    readonly property var flow: agent.flow

    PolkitAgent {
        id: agent
        onIsActiveChanged: {
            input.text = "";
            if (!isActive) return;
            win.screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0];
            input.forceActiveFocus();
        }
    }
    Connections {
        target: win.flow
        function onIsResponseRequiredChanged() { if (win.flow?.isResponseRequired) { input.text = ""; input.forceActiveFocus(); } }
    }

    function submit() {
        if (!flow?.isResponseRequired) return;
        flow.submit(input.text);
        input.text = "";
    }
    function cancel() { flow?.cancelAuthenticationRequest() }

    WlrLayershell.namespace: "senha"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    visible: agent.isActive

    MouseArea { anchors.fill: parent } // clique fora não fecha nem passa para o app de trás

    Box {
        id: dialog
        anchors.centerIn: parent
        width: 360
        height: body.implicitHeight + 44

        Label { anchors.horizontalCenter: parent.horizontalCenter; y: 4; text: "Autorização" }
        Rectangle { y: 21; width: parent.width; height: 1; color: Theme.fg }

        Column {
            id: body
            x: 16; y: 33
            width: parent.width - 32
            spacing: 10

            Label {
                width: parent.width
                text: win.flow?.message ?? ""
                wrapMode: Text.Wrap
                maximumLineCount: 6
            }
            Label { // identifica o pedido mesmo se a mensagem for vaga
                width: parent.width
                text: win.flow?.actionId ?? ""
                color: Theme.dim
                elide: Text.ElideMiddle
            }
            Rectangle {
                width: parent.width; height: 23
                color: Theme.bg
                border.color: win.flow?.failed ? Theme.crit : Theme.fg
                TextInput {
                    id: input
                    x: 7; width: parent.width - 14
                    anchors.verticalCenter: parent.verticalCenter
                    clip: true
                    focus: true
                    echoMode: win.flow?.responseVisible ? TextInput.Normal : TextInput.Password
                    color: Theme.fg
                    font.family: Theme.font
                    font.pixelSize: 12
                    onAccepted: win.submit()
                    Keys.onEscapePressed: win.cancel()
                }
            }
            Label {
                width: parent.width
                text: win.flow?.supplementaryMessage || (win.flow?.failed ? "Senha incorreta" : win.flow?.isResponseRequired ? "Senha de " + Quickshell.env("USER") : "Verificando...")
                color: win.flow?.failed || win.flow?.supplementaryIsError ? Theme.crit : Theme.dim
                wrapMode: Text.Wrap
            }
            Row {
                anchors.right: parent.right
                spacing: 8
                Key { width: 80; text: "Cancelar"; onClicked: win.cancel() }
                Key { width: 80; text: "OK"; enabled: win.flow?.isResponseRequired ?? false; onClicked: win.submit() }
            }
        }
    }
}
