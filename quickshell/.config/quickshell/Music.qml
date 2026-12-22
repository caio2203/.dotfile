// Música do Spotify ao lado dos workspaces, como era na Waybar; o clique vira uma janela com capa e controles.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import Quickshell.Wayland

PanelWindow {
    id: win

    screen: Sys.mainScreen

    readonly property MprisPlayer player: Mpris.players.values.find(p =>
        p.dbusName.endsWith(".spotify") && p.playbackState !== MprisPlaybackState.Stopped) ?? null
    property bool open: false
    readonly property bool expanded: open && player !== null
    readonly property bool fullscreen: Hyprland.monitorFor(screen)?.activeWorkspace?.hasFullscreen ?? false

    onPlayerChanged: if (!player) open = false

    function time(s) {
        const t = Math.max(0, Math.floor(s));
        return Math.floor(t / 60) + ":" + String(t % 60).padStart(2, "0");
    }

    // Overlay para a janela aberta ficar acima de tudo. A superfície tem tamanho fixo e só a caixa anima;
    // a máscara deixa o resto clicável por baixo.
    WlrLayershell.namespace: "musica"
    WlrLayershell.layer: WlrLayer.Overlay
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; left: true }
    margins { top: 8; left: 8 + Sys.workspacesWidth + 11 } // 8 de gap + 3 da sombra
    implicitWidth: 385
    implicitHeight: 180
    color: "transparent"
    visible: player !== null && !fullscreen
    mask: Region { item: box }

    // clique fora fecha a janela
    HyprlandFocusGrab {
        windows: [win]
        active: win.expanded
        onCleared: win.open = false
    }

    // o MPRIS não avisa a cada segundo: relê a posição enquanto toca
    Timer {
        interval: 1000
        repeat: true
        running: win.visible && (win.player?.isPlaying ?? false)
        onTriggered: win.player?.positionChanged()
    }

    Box {
        id: box
        width: win.expanded ? 320 : Math.round(compact.implicitWidth) + 18
        height: win.expanded ? 142 : 21 // 21 = altura das ilhas da Waybar
        Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
        Behavior on height { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

        Item { // recorta o conteúdo enquanto a caixa anima
            anchors.fill: parent
            clip: true

            MouseArea {
                anchors.fill: parent
                enabled: !win.expanded
                onClicked: win.open = true
            }

            // fechada
            Row {
                id: compact
                visible: !win.expanded
                anchors.centerIn: parent
                spacing: 8

                Label {
                    width: Math.min(implicitWidth, 300)
                    text: win.player ? (win.player.isPlaying ? "▶ " : "II ") + win.player.trackArtist + " — " + win.player.trackTitle : ""
                    color: win.player?.isPlaying ? Theme.fg : Theme.dim
                }
                Label {
                    width: Math.max(36, implicitWidth) // fixa: os dígitos variam de largura e a caixa tremeria
                    horizontalAlignment: Text.AlignRight
                    text: win.time(win.player?.position ?? 0)
                    color: Theme.dim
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
                    text: "Spotify"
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
                Meter {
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
}
