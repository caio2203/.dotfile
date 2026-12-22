// Caixa de 1px com sombra dura de 3px (a sombra fica fora do tamanho da caixa).
import QtQuick

Rectangle {
    color: Theme.bg
    border.color: Theme.fg
    Rectangle { z: -1; x: 3; y: parent.height; width: parent.width; height: 3; color: Theme.shadow }
    Rectangle { z: -1; x: parent.width; y: 3; width: 3; height: parent.height; color: Theme.shadow }
}
