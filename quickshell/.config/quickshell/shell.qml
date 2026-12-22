// Ilha central: hora, música (Spotify) e OSD numa caixa que vira janela ao clicar.
// Cores e fonte em Theme.qml (gerado da paleta). Doc: https://quickshell.org/docs
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Wayland

PanelWindow {
    id: win

    // monitor principal = o externo; sem ele, a tela interna
    screen: Quickshell.screens.find(s => !s.name.startsWith("eDP")) ?? Quickshell.screens[0] ?? null

    readonly property MprisPlayer player: Mpris.players.values.find(p =>
        p.dbusName.endsWith(".spotify") && p.playbackState !== MprisPlaybackState.Stopped) ?? null
    property bool open: false
    readonly property bool expanded: open && player !== null
    property bool preferClock: false // botão direito alterna música e hora
    readonly property bool showMusic: player !== null && !preferClock
    readonly property bool fullscreen: Hyprland.monitorFor(screen)?.activeWorkspace?.hasFullscreen ?? false

    property bool osd: false
    property string osdText: ""
    property int osdValue: 0
    property bool osdCritical: false

    onPlayerChanged: if (!player) open = false

    function time(s) {
        const t = Math.max(0, Math.floor(s));
        return Math.floor(t / 60) + ":" + String(t % 60).padStart(2, "0");
    }

    // A superfície tem tamanho fixo e só a caixa anima; a máscara deixa o resto clicável por baixo.
    // Overlay: fica acima da Waybar, e o OSD aparece até em tela cheia.
    WlrLayershell.namespace: "ilha"
    WlrLayershell.layer: WlrLayer.Overlay
    exclusionMode: ExclusionMode.Ignore
    anchors.top: true
    margins.top: 8 // = gaps_out e margem da Waybar
    implicitWidth: 443
    implicitHeight: 180
    color: "transparent"
    visible: !fullscreen || osd
    mask: Region { item: box }

    // clique fora fecha a janela
    HyprlandFocusGrab {
        windows: [win]
        active: win.expanded
        onCleared: win.open = false
    }

    // hypr/scripts/osd.sh chama: qs ipc call ilha osd <texto> <0-100> <normal|critical>
    IpcHandler {
        target: "ilha"
        function osd(text: string, value: int, urgency: string): void {
            win.osdText = text;
            win.osdValue = Math.max(0, Math.min(100, value));
            win.osdCritical = urgency === "critical";
            win.osd = true;
            osdTimer.restart();
        }
    }
    Timer { id: osdTimer; interval: 1200; onTriggered: win.osd = false }

    SystemClock { id: clock; precision: SystemClock.Minutes }

    // o MPRIS não avisa a cada segundo: relê a posição enquanto toca
    Timer {
        interval: 1000
        repeat: true
        running: win.visible && (win.player?.isPlaying ?? false)
        onTriggered: win.player?.positionChanged()
    }

    component Label: Text {
        color: Theme.fg
        font.family: Theme.font
        font.pixelSize: 12
        renderType: Text.NativeRendering
        textFormat: Text.PlainText // título de música é texto de fora: sem HTML
        elide: Text.ElideRight
    }
    component Bar: Rectangle {
        property real value: 0 // 0 a 1
        property color fill: Theme.fg
        height: 8
        color: Theme.bg
        border.color: fill
        Rectangle {
            x: 2; y: 2
            height: parent.height - 4
            width: Math.round((parent.width - 4) * Math.max(0, Math.min(1, parent.value)))
            color: parent.fill
        }
    }
    component Key: Rectangle {
        id: key
        property alias text: keyLabel.text
        signal clicked
        width: 56; height: 21
        color: area.pressed ? Theme.fg : area.containsMouse ? Theme.line : Theme.bg
        border.color: enabled ? Theme.fg : Theme.line
        Label {
            id: keyLabel
            anchors.centerIn: parent
            color: !key.enabled ? Theme.line : area.pressed ? Theme.bg : Theme.fg
        }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: key.clicked() }
    }

    Rectangle { // sombra dura
        x: box.x + 3; y: box.y + 3
        width: box.width; height: box.height
        color: Theme.shadow
    }

    Rectangle {
        id: box
        x: Math.round((win.width - width) / 2)
        width: win.expanded ? 320 : Math.round(compact.implicitWidth) + 18
        height: win.expanded ? 142 : 21 // 21 = altura das ilhas da Waybar
        color: Theme.bg
        border.color: win.osd && win.osdCritical ? Theme.crit : Theme.fg
        clip: true
        Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
        Behavior on height { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

        MouseArea {
            anchors.fill: parent
            enabled: win.player !== null && !win.expanded
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: mouse => {
                if (mouse.button === Qt.RightButton) win.preferClock = !win.preferClock;
                else win.open = true;
            }
        }

        // fechada: OSD, música ou hora
        Row {
            id: compact
            visible: !win.expanded
            anchors.centerIn: parent
            spacing: 8

            Label {
                visible: win.osd
                text: win.osdText
                color: win.osdCritical ? Theme.crit : Theme.fg
            }
            Bar {
                visible: win.osd
                anchors.verticalCenter: parent.verticalCenter
                width: 100
                value: win.osdValue / 100
                fill: win.osdCritical ? Theme.crit : Theme.fg
            }

            Label {
                visible: !win.osd && win.showMusic
                width: Math.min(implicitWidth, 300)
                text: win.player ? (win.player.isPlaying ? "▶ " : "II ") + win.player.trackArtist + " — " + win.player.trackTitle : ""
                color: win.player?.isPlaying ? Theme.fg : Theme.dim
            }
            Label {
                visible: !win.osd && win.showMusic
                width: Math.max(36, implicitWidth) // fixa: os dígitos variam de largura e a caixa tremeria
                horizontalAlignment: Text.AlignRight
                text: win.time(win.player?.position ?? 0)
                color: Theme.dim
            }

            Label {
                visible: !win.osd && !win.showMusic
                text: Qt.formatDateTime(clock.date, "HH:mm")
            }
        }

        // aberta: janela com título, capa em 1 bit e controles
        Item {
            visible: win.expanded
            width: 320; height: 142
            anchors.horizontalCenter: parent.horizontalCenter

            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 4
                text: win.osd ? win.osdText : "Spotify"
                color: win.osd && win.osdCritical ? Theme.crit : Theme.fg
            }
            Rectangle { y: 21; width: parent.width; height: 1; color: Theme.fg }
            MouseArea { width: parent.width; height: 21; onClicked: win.open = false }
            Rectangle { x: 8; y: 5; width: 11; height: 11; color: Theme.bg; border.color: Theme.fg }

            Rectangle {
                x: 10; y: 32
                width: 74; height: 74
                color: Theme.bg
                border.color: Theme.fg
                Canvas {
                    id: cover
                    readonly property string url: win.player?.trackArtUrl ?? ""
                    x: 1; y: 1
                    width: 72; height: 72
                    onUrlChanged: { if (url) loadImage(url); requestPaint(); }
                    onImageLoaded: requestPaint()
                    onPaint: {
                        const ctx = getContext("2d");
                        ctx.clearRect(0, 0, width, height);
                        if (!url || !isImageLoaded(url)) return;
                        ctx.drawImage(url, 0, 0, width, height);
                        // dithering ordenado (Bayer 4x4): cada pixel vira preto ou FG
                        const m = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
                        const img = ctx.getImageData(0, 0, width, height), d = img.data;
                        for (let i = 0; i < d.length; i += 4) {
                            const p = i / 4, px = p % img.width, py = Math.floor(p / img.width);
                            const on = 0.299 * d[i] + 0.587 * d[i + 1] + 0.114 * d[i + 2] > (m[(py % 4) * 4 + px % 4] + 0.5) * 16;
                            const c = on ? Theme.fg : Theme.bg;
                            d[i] = c.r * 255; d[i + 1] = c.g * 255; d[i + 2] = c.b * 255; d[i + 3] = 255;
                        }
                        ctx.drawImage(img, 0, 0);
                    }
                }
            }

            Label { x: 96; y: 32; width: 212; text: win.player?.trackTitle ?? "" }
            Label { x: 96; y: 50; width: 212; text: win.player?.trackArtist ?? ""; color: Theme.dim }
            Bar {
                x: 96; y: 74
                width: 212
                value: win.player && win.player.length > 0 ? win.player.position / win.player.length : 0
            }
            Label { x: 96; y: 90; text: win.time(win.player?.position ?? 0); color: Theme.dim }
            Label { x: 308 - width; y: 90; text: win.time(win.player?.length ?? 0); color: Theme.dim }

            Row {
                x: 96; y: 112
                width: 212
                spacing: 22
                Key { text: "|<"; enabled: win.player?.canGoPrevious ?? false; onClicked: win.player.previous() }
                Key { text: win.player?.isPlaying ? "II" : "▶"; enabled: win.player?.canTogglePlaying ?? false; onClicked: win.player.togglePlaying() }
                Key { text: ">|"; enabled: win.player?.canGoNext ?? false; onClicked: win.player.next() }
            }
        }
    }
}
