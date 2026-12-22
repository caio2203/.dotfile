// Barra de progresso; com interactive, arrastar ou rolar emite moved(0 a 1).
import QtQuick

Rectangle {
    id: root
    property real value: 0
    property color fill: Theme.fg
    property bool interactive: false
    signal moved(real v)

    height: 8
    color: Theme.bg
    border.color: fill
    Rectangle {
        x: 2; y: 2
        height: parent.height - 4
        width: Math.round((parent.width - 4) * Math.max(0, Math.min(1, root.value)))
        color: root.fill
    }
    MouseArea {
        anchors.fill: parent
        anchors.margins: -5 // alvo maior que o traço
        enabled: root.interactive
        function send(x) { root.moved(Math.max(0, Math.min(1, (x - 5) / root.width))) }
        onPressed: mouse => send(mouse.x)
        onPositionChanged: mouse => send(mouse.x)
        onWheel: wheel => root.moved(Math.max(0, Math.min(1, root.value + (wheel.angleDelta.y > 0 ? 0.05 : -0.05))))
    }
}
