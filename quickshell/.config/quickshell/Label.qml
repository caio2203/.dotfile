import QtQuick

Text {
    color: Theme.fg
    font.family: Theme.font
    font.pixelSize: 12
    renderType: Text.NativeRendering
    textFormat: Text.PlainText // músicas, redes e notificações são texto de fora: sem HTML
    elide: Text.ElideRight
}
