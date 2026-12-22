// Papel de parede (o mesmo arquivo do hyprpaper.conf e do bloqueio).
import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    required property var modelData
    screen: modelData

    WlrLayershell.namespace: "papel-de-parede"
    WlrLayershell.layer: WlrLayer.Background
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: Theme.bg
    mask: Region {} // cliques passam direto

    Image {
        anchors.fill: parent
        source: "file://" + Quickshell.env("HOME") + "/Imagens/wallpaper/wallpaperflare.com_wallpaper_full_hd.jpg"
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        smooth: false // arte ASCII: nítida
    }
}
