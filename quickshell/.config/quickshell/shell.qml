// Casca do desktop: papel de parede, barra, relógio, música, notificações, menus, controles, pedido de senha e bloqueio num processo só.
// Cores e fonte em Theme.qml (gerado da paleta). Doc: https://quickshell.org/docs
import QtQuick
import Quickshell

ShellRoot {
    Variants { model: Quickshell.screens; Wallpaper {} }
    Variants { model: Quickshell.screens; Bar {} }
    Variants { model: Quickshell.screens; Clock {} }
    Music {}
    Popups {}
    Menus {}
    Controls {}
    Polkit {}
    Lock {}
}
