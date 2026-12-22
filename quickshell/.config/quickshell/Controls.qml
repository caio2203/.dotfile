// Painel de controles: som, Bluetooth, Wi-Fi, energia e histórico de notificações.
// Abre no clique dos medidores da barra ou com: qs ipc call controles alternar
import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Wayland

PanelWindow {
    id: win
    readonly property int inner: 304
    readonly property var nodes: Pipewire.nodes.values
    // saídas desligadas da tomada (HDMI sem monitor) não aparecem, a não ser a que está em uso
    readonly property var sinks: nodes.filter(n => n.audio && n.isSink && !n.isStream && (n === Sys.sink || !unplugged(n)))
    readonly property var sources: nodes.filter(n => n.audio && !n.isSink && !n.isStream)
    readonly property var streams: nodes.filter(n => n.audio && n.isStream && (n.type & PwNodeType.AudioOutStream) === PwNodeType.AudioOutStream)
    readonly property var bt: Bluetooth.defaultAdapter
    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    property bool audioMore: false
    property var cards: [] // placas de som: { id, name, active, profiles: [{ index, text }], off: [dispositivos sem nada plugado] }
    property var forgetting: null // aparelho ou rede esperando confirmar "Esquecer"
    property var askNetwork: null // rede esperando senha
    property string wifiError: ""

    function close() { Sys.controlsScreen = null }
    function unplugged(n) {
        const card = cards.find(c => String(c.id) === String(n.properties["device.id"]));
        return card?.off.includes(String(n.properties["card.profile.device"])) ?? false;
    }

    // perfis de placa: o Quickshell não expõe, então vêm do pw-dump
    Process {
        id: dump
        command: ["pw-dump", "Device"]
        stdout: StdioCollector {
            onStreamFinished: {
                let all;
                try { all = JSON.parse(text); } catch (e) { return; } // pipewire reiniciando: tenta na próxima
                const next = all.filter(o => o.info?.props?.["media.class"] === "Audio/Device").map(o => {
                    const params = o.info.params, routes = params.EnumRoute ?? [];
                    return {
                        id: o.id,
                        name: o.info.props["device.description"] ?? o.info.props["device.name"],
                        active: params.Profile?.[0]?.index ?? -1,
                        profiles: (params.EnumProfile ?? []).filter(x => x.available !== "no").map(x => ({ index: x.index, text: x.description })),
                        off: routes.filter(x => x.available === "no").reduce((a, x) => a.concat(x.devices), [])
                            .filter(d => !routes.some(x => x.available !== "no" && x.devices.includes(d))).map(String)
                    };
                });
                if (JSON.stringify(next) !== JSON.stringify(win.cards)) win.cards = next;
            }
        }
    }
    Timer { interval: 2000; repeat: true; triggeredOnStart: true; running: win.visible; onTriggered: dump.running = true }
    Process { id: setProfile; onExited: dump.running = true }

    BtAgent { id: agent; running: win.visible && (win.bt?.enabled ?? false) }

    // o Quickshell não liga adaptador bloqueado pelo rfkill: desbloqueia e tenta até ele aceitar (o USB pode reconectar)
    function toggleBluetooth() {
        if (bt?.enabled) { bt.enabled = false; return; }
        Quickshell.execDetached(["rfkill", "unblock", "bluetooth"]);
        btRetry.tries = 0;
        btRetry.start();
    }
    Timer {
        id: btRetry
        property int tries: 0
        interval: 500
        repeat: true
        onTriggered: {
            if (win.bt?.enabled || ++tries > 12) stop();
            else if (win.bt && win.bt.state !== BluetoothAdapterState.Blocked) win.bt.enabled = true;
        }
    }

    IpcHandler {
        target: "controles"
        function alternar(): void {
            Sys.controlsScreen = win.visible ? null
                : Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0];
        }
    }

    WlrLayershell.namespace: "controles"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    screen: Sys.controlsScreen ?? Quickshell.screens[0] ?? null
    visible: Sys.controlsScreen !== null
    onVisibleChanged: {
        askNetwork = null;
        forgetting = null;
        audioMore = false;
        wifiError = "";
        if (!visible && bt?.enabled) bt.pairable = false; // o agente liga; sem o painel ninguém pareia
        if (!visible && bt?.discovering) bt.discovering = false;
        if (visible) keys.forceActiveFocus();
    }

    PwObjectTracker { objects: win.visible ? win.nodes.filter(n => n.audio) : [] }
    // só procura redes com o painel aberto
    Binding { target: win.wifi; when: win.wifi !== null; property: "scannerEnabled"; value: win.visible && Networking.wifiEnabled }

    MouseArea { anchors.fill: parent; onClicked: win.close() }

    component Line: Rectangle { width: 320; height: 1; x: -8; color: Theme.line }
    component Head: Item { // título da seção + botões à direita
        property alias text: headLabel.text
        default property alias buttons: headRow.data
        width: win.inner; height: 21
        Label { id: headLabel; anchors.verticalCenter: parent.verticalCenter }
        Row { id: headRow; anchors.right: parent.right; spacing: 6 }
    }
    component Entry: Rectangle { // linha clicável: nome à esquerda, estado à direita
        id: entry
        property alias text: entryLabel.text
        property alias info: entryInfo.text
        property bool marked: false
        signal clicked
        signal rightClicked
        width: win.inner; height: 19
        color: marked ? Theme.fg : entryArea.containsMouse ? Theme.line : Theme.bg
        Label {
            id: entryLabel
            x: 6; anchors.verticalCenter: parent.verticalCenter
            width: parent.width - entryInfo.implicitWidth - 20
            color: entry.marked ? Theme.bg : Theme.fg
        }
        Label {
            id: entryInfo
            anchors.right: parent.right; anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            color: entry.marked ? Theme.bg : Theme.dim
        }
        MouseArea { id: entryArea; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: mouse => mouse.button === Qt.RightButton ? entry.rightClicked() : entry.clicked() }
    }
    component Forget: Row { // confirmação que abre abaixo da linha no botão direito
        id: forget
        property var target: null
        visible: target !== null && win.forgetting === target
        height: visible ? 27 : 0
        spacing: 6
        Label { width: win.inner - 156; height: 27; verticalAlignment: Text.AlignVCenter; text: "  Esquecer?" }
        Key { y: 3; width: 72; text: "Não"; onClicked: win.forgetting = null }
        Key { y: 3; width: 72; text: "Esquecer"; onClicked: { win.forgetting = null; forget.target.forget(); } }
    }
    component Volume: Item { // nome (clique = mudo), barra arrastável e valor
        id: vol
        property var node: null
        property string name: ""
        readonly property bool muted: node?.audio?.muted ?? false
        width: win.inner; height: 19
        visible: node !== null
        Label {
            width: 88
            anchors.verticalCenter: parent.verticalCenter
            text: vol.name
            color: vol.muted ? Theme.crit : Theme.fg
            MouseArea { anchors.fill: parent; onClicked: if (vol.node?.audio) vol.node.audio.muted = !vol.muted }
        }
        Meter {
            x: 94
            anchors.verticalCenter: parent.verticalCenter
            width: 160
            interactive: true
            value: vol.node?.audio?.volume ?? 0
            fill: vol.muted ? Theme.crit : Theme.fg
            onMoved: v => { if (vol.node?.audio) vol.node.audio.volume = v }
        }
        Label {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: vol.muted ? "mudo" : Math.round((vol.node?.audio?.volume ?? 0) * 100) + "%"
            color: vol.muted ? Theme.crit : Theme.dim
        }
    }

    Box {
        id: panel
        anchors.right: parent.right
        anchors.rightMargin: 11
        y: 40
        width: 320
        height: Math.min(body.implicitHeight + 38, win.height - 60)
        MouseArea { anchors.fill: parent } // clique dentro não fecha

        Label { anchors.horizontalCenter: parent.horizontalCenter; y: 4; text: "Controles" }
        Rectangle { x: 8; y: 5; width: 11; height: 11; color: Theme.bg; border.color: Theme.fg }
        MouseArea { width: parent.width; height: 21; onClicked: win.close() }
        Rectangle { y: 21; width: parent.width; height: 1; color: Theme.fg }
        Item { id: keys; focus: true; Keys.onEscapePressed: win.close() }

        Flickable {
            x: 1; y: 22
            width: 318; height: parent.height - 23
            contentHeight: body.implicitHeight + 15
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: body
                x: 7; y: 8
                width: win.inner
                spacing: 6

                // ---- som
                Head { text: "Som"; Key { text: "Perfis"; selected: win.audioMore; onClicked: win.audioMore = !win.audioMore } }
                Volume { node: Sys.sink; name: "Saída" }
                Column {
                    visible: win.sinks.length > 1
                    Repeater {
                        model: ScriptModel { values: win.sinks }
                        Entry {
                            required property var modelData
                            text: modelData?.nickname || modelData?.description || ""
                            marked: modelData === Sys.sink
                            onClicked: Pipewire.preferredDefaultAudioSink = modelData
                        }
                    }
                }
                Volume { node: Sys.source; name: "Microfone" }
                Column {
                    visible: win.sources.length > 1
                    Repeater {
                        model: ScriptModel { values: win.sources }
                        Entry {
                            required property var modelData
                            text: modelData?.nickname || modelData?.description || ""
                            marked: modelData === Sys.source
                            onClicked: Pipewire.preferredDefaultAudioSource = modelData
                        }
                    }
                }
                Column {
                    visible: win.streams.length > 0
                    Repeater {
                        model: ScriptModel { values: win.streams }
                        Volume {
                            required property var modelData
                            node: modelData
                            name: modelData?.properties["application.name"] || modelData?.name || ""
                        }
                    }
                }
                Column { // perfil de cada placa (estéreo, digital, viva-voz do fone, desligada)
                    visible: win.audioMore
                    Repeater {
                        model: win.cards
                        Column {
                            id: card
                            required property var modelData
                            Label { width: win.inner; height: 21; verticalAlignment: Text.AlignVCenter; text: card.modelData.name; color: Theme.dim }
                            Repeater {
                                model: card.modelData.profiles
                                Entry {
                                    required property var modelData
                                    text: modelData.text
                                    marked: modelData.index === card.modelData.active
                                    onClicked: setProfile.exec(["wpctl", "set-profile", String(card.modelData.id), String(modelData.index)])
                                }
                            }
                        }
                    }
                }
                Line {}

                // ---- bluetooth
                Head {
                    text: "Bluetooth"
                    Key {
                        text: win.bt?.discovering ? "Parar" : "Buscar"
                        visible: win.bt?.enabled ?? false
                        selected: win.bt?.discovering ?? false
                        onClicked: win.bt.discovering = !win.bt.discovering
                    }
                    Key {
                        text: win.bt?.enabled ? "Ligado" : btRetry.running ? "..." : "Desl."
                        selected: win.bt?.enabled ?? false
                        onClicked: win.toggleBluetooth()
                    }
                }
                Column {
                    visible: win.bt?.enabled ?? false
                    Repeater {
                        // pareados sempre; os novos só durante a busca e se tiverem nome
                        model: ScriptModel {
                            values: (win.bt?.devices.values ?? []).filter(d => d.paired || (win.bt.discovering && d.deviceName))
                                .sort((a, b) => b.connected - a.connected || b.paired - a.paired || a.name.localeCompare(b.name))
                        }
                        Column {
                            id: deviceRow
                            required property var modelData
                            Entry {
                                id: device
                                readonly property var modelData: deviceRow.modelData
                                onRightClicked: if (modelData.paired) win.forgetting = modelData
                                property bool justPaired: false
                                text: modelData?.name ?? ""
                                info: !modelData ? "" : modelData.pairing ? "pareando"
                                    : modelData.state === BluetoothDeviceState.Connecting ? "conectando"
                                    : modelData.connected ? (modelData.batteryAvailable ? Math.round(modelData.battery * 100) + "%  " : "") + "conectado"
                                    : modelData.paired ? "" : "novo"
                                marked: modelData?.connected ?? false
                                onClicked: {
                                    if (modelData.connected) modelData.disconnect();
                                    else if (modelData.paired) modelData.connect();
                                    else { justPaired = true; modelData.pair(); }
                                }
                                Connections {
                                    target: device.modelData
                                    function onPairedChanged() {
                                        if (!device.justPaired || !device.modelData.paired) return;
                                        device.justPaired = false;
                                        device.modelData.trusted = true; // reconecta sozinho depois
                                        device.modelData.connect();
                                    }
                                }
                            }
                            Forget { target: deviceRow.modelData }
                        }
                    }
                }
                Column { // pedido do agente durante o pareamento
                    visible: agent.question !== ""
                    spacing: 4
                    onVisibleChanged: if (visible && agent.kind === "input") { pin.text = ""; pin.forceActiveFocus(); }
                    Label { width: win.inner; text: ((win.bt?.devices.values.find(d => d.pairing)?.name ?? "") + "  " + agent.question).trim(); wrapMode: Text.Wrap }
                    Rectangle {
                        visible: agent.kind === "input"
                        width: win.inner; height: 23
                        color: Theme.bg
                        border.color: Theme.fg
                        TextInput {
                            id: pin
                            x: 7; width: parent.width - 14
                            anchors.verticalCenter: parent.verticalCenter
                            clip: true
                            maximumLength: 16
                            validator: RegularExpressionValidator { regularExpression: /[A-Za-z0-9]+/ }
                            color: Theme.fg
                            font.family: Theme.font
                            font.pixelSize: 12
                            onAccepted: { agent.answer(text); keys.forceActiveFocus(); }
                            Keys.onEscapePressed: { agent.clear(); win.bt?.devices.values.find(d => d.pairing)?.cancelPair(); keys.forceActiveFocus(); }
                        }
                    }
                    Row {
                        visible: agent.kind === "confirm"
                        spacing: 6
                        Key { text: "Não"; onClicked: agent.answer("no") }
                        Key { text: "Sim"; onClicked: agent.answer("yes") }
                    }
                }
                Line {}

                // ---- rede
                Head {
                    text: Sys.wired ? "Rede (cabo)" : "Rede"
                    Key {
                        text: Networking.wifiEnabled ? "Wi-Fi" : "Desl."
                        enabled: win.wifi !== null && Networking.wifiHardwareEnabled
                        selected: Networking.wifiEnabled
                        onClicked: Networking.wifiEnabled = !Networking.wifiEnabled
                    }
                }
                Column {
                    visible: Networking.wifiEnabled
                    Repeater {
                        model: ScriptModel {
                            values: (win.wifi?.networks.values ?? []).filter(n => n.name)
                                .sort((a, b) => b.connected - a.connected || b.known - a.known || b.signalStrength - a.signalStrength).slice(0, 6)
                        }
                        Column {
                            id: netRow
                            required property var modelData
                            Entry {
                                id: net
                                readonly property var modelData: netRow.modelData
                                onRightClicked: if (modelData.known) win.forgetting = modelData
                                readonly property bool psk: [WifiSecurityType.Wpa2Psk, WifiSecurityType.WpaPsk, WifiSecurityType.Sae].includes(modelData?.security)
                                readonly property bool free: [WifiSecurityType.Open, WifiSecurityType.Owe].includes(modelData?.security)
                                text: modelData?.name ?? ""
                                info: !modelData ? "" : modelData.connected ? "conectada" : modelData.stateChanging ? "conectando"
                                    : Math.round(modelData.signalStrength * 100) + "%"
                                marked: modelData?.connected ?? false
                                onClicked: {
                                    win.wifiError = "";
                                    win.askNetwork = null;
                                    if (modelData.connected) modelData.disconnect();
                                    else if (modelData.known || free) modelData.connect();
                                    else if (psk) { win.askNetwork = modelData; password.text = ""; password.forceActiveFocus(); }
                                    else win.wifiError = "Rede corporativa: configure com nmcli";
                                }
                                Connections {
                                    target: net.modelData
                                    function onConnectionFailed(reason) {
                                        win.wifiError = "Não conectou em " + net.modelData.name;
                                        if (net.psk) { win.askNetwork = net.modelData; password.text = ""; password.forceActiveFocus(); }
                                    }
                                }
                            }
                            Forget { target: netRow.modelData }
                        }
                    }
                }
                Label { visible: win.wifiError !== ""; width: win.inner; text: win.wifiError; color: Theme.crit }
                Column {
                    visible: win.askNetwork !== null
                    spacing: 4
                    Label { width: win.inner; text: "Senha de " + (win.askNetwork?.name ?? "") }
                    Rectangle {
                        width: win.inner; height: 23
                        color: Theme.bg
                        border.color: Theme.fg
                        TextInput {
                            id: password
                            x: 7; width: parent.width - 14
                            anchors.verticalCenter: parent.verticalCenter
                            clip: true
                            echoMode: TextInput.Password
                            color: Theme.fg
                            font.family: Theme.font
                            font.pixelSize: 12
                            Keys.onEscapePressed: { text = ""; win.askNetwork = null; keys.forceActiveFocus(); }
                            onAccepted: {
                                if (text.length < 8) return; // mínimo do WPA
                                win.askNetwork.connectWithPsk(text);
                                text = "";
                                win.wifiError = "";
                                win.askNetwork = null;
                                keys.forceActiveFocus();
                            }
                        }
                    }
                }
                Line {}

                // ---- energia
                Head { text: "Desempenho" }
                Row {
                    spacing: 8
                    Repeater {
                        model: [["Economia", PowerProfile.PowerSaver], ["Equilíbrio", PowerProfile.Balanced], ["Máximo", PowerProfile.Performance]]
                        Key {
                            required property var modelData
                            width: 96
                            text: modelData[0]
                            enabled: modelData[1] !== PowerProfile.Performance || PowerProfiles.hasPerformanceProfile
                            selected: PowerProfiles.profile === modelData[1]
                            onClicked: PowerProfiles.profile = modelData[1]
                        }
                    }
                }
                Line {}

                // ---- histórico de notificações
                Head {
                    text: "Notificações"
                    Key {
                        text: "Limpar"
                        visible: Sys.notifications.values.length > 0
                        onClicked: [...Sys.notifications.values].forEach(n => n.dismiss())
                    }
                }
                Label { visible: Sys.notifications.values.length === 0; text: "Nenhuma"; color: Theme.dim }
                Column {
                    visible: Sys.notifications.values.length > 0
                    Repeater {
                        model: ScriptModel { values: [...Sys.notifications.values].reverse().slice(0, 8) }
                        Entry {
                            required property var modelData
                            text: modelData ? modelData.summary + (modelData.body ? " — " + modelData.body.replace(/\s+/g, " ") : "") : ""
                            info: "x"
                            onClicked: modelData.dismiss()
                        }
                    }
                }
            }
        }
    }
}
