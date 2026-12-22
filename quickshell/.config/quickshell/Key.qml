// Botão: inverte ao apertar; selected mantém invertido.
import QtQuick

Rectangle {
    id: key
    property alias text: label.text
    property bool selected: false
    readonly property bool inverted: area.pressed || selected
    signal clicked

    width: 56; height: 21
    color: inverted ? Theme.fg : area.containsMouse ? Theme.line : Theme.bg
    border.color: enabled ? Theme.fg : Theme.line
    Label {
        id: label
        anchors.centerIn: parent
        color: !key.enabled ? Theme.line : key.inverted ? Theme.bg : Theme.fg
    }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: key.clicked() }
}
