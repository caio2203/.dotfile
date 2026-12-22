// Casca do desktop: barra, relógio, música, notificações, menus e controles num processo só.
// Cores e fonte em Theme.qml (gerado da paleta). Doc: https://quickshell.org/docs
import QtQuick
import Quickshell

ShellRoot {
    Variants { model: Quickshell.screens; Bar {} }
    Variants { model: Quickshell.screens; Clock {} }
    Music {}
    Popups {}
    Menus {}
    Controls {}
}
