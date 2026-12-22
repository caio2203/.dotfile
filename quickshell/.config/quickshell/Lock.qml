// Tela de bloqueio (Super+L e antes de suspender). Quem chama é hypr/scripts/lock.sh, que cai no hyprlock se
// esta não confirmar. O arquivo de marca faz o Quickshell rebloquear se reiniciar no meio de um bloqueio.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam
import Quickshell.Wayland

Scope {
    id: root
    readonly property string mark: Quickshell.env("XDG_RUNTIME_DIR") + "/quickshell-bloqueado"
    property string password: ""
    property string error: ""

    function lock_() {
        if (session.locked) return;
        password = "";
        error = "";
        Quickshell.execDetached(["touch", mark]);
        session.locked = true;
    }
    function submit(text) {
        if (pam.active || text === "") return;
        password = text;
        error = "";
        pam.start();
    }

    IpcHandler {
        target: "bloqueio"
        function bloquear(): void { root.lock_() }
        function estado(): bool { return session.secure } // true só com todas as telas cobertas
    }

    FileView { path: root.mark; printErrors: false; onLoaded: root.lock_() }

    PamContext {
        id: pam
        config: "login"
        onPamMessage: {
            if (responseRequired) respond(root.password);
            else if (messageIsError) root.error = message; // ex.: conta travada por tentativas
        }
        onCompleted: result => {
            root.password = "";
            if (result === PamResult.Success) {
                Quickshell.execDetached(["rm", "-f", root.mark]);
                session.locked = false;
            } else if (root.error === "") {
                root.error = "Senha incorreta";
            }
        }
        onError: { root.password = ""; root.error = "Falha na autenticação"; }
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }

    WlSessionLock {
        id: session
        WlSessionLockSurface {
            id: surface
            color: Theme.bg

            Image {
                anchors.fill: parent
                source: "file://" + Quickshell.env("HOME") + "/Imagens/wallpaper/wallpaperflare.com_wallpaper_full_hd.jpg"
                fillMode: Image.PreserveAspectCrop
                smooth: false
            }
            MouseArea { anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.BlankCursor; onClicked: input.forceActiveFocus() }

            Box {
                anchors.centerIn: parent
                width: 360; height: 200

                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 24
                    text: Qt.formatDateTime(clock.date, "HH:mm")
                    font.pixelSize: 52
                }
                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 84
                    text: clock.date.toLocaleString(Qt.locale("pt_BR"), "dddd, d 'de' MMMM")
                    color: Theme.dim
                }
                Rectangle {
                    x: 30; y: 118
                    width: 300; height: 32
                    color: Theme.bg
                    border.color: root.error !== "" ? Theme.crit : Theme.fg
                    TextInput {
                        id: input
                        anchors.fill: parent
                        anchors.margins: 8
                        focus: true
                        clip: true
                        readOnly: pam.active
                        echoMode: TextInput.Password
                        horizontalAlignment: TextInput.AlignHCenter
                        color: Theme.fg
                        font.family: Theme.font
                        font.pixelSize: 12
                        cursorDelegate: Item {}
                        onTextEdited: root.error = ""
                        onAccepted: { root.submit(text); text = ""; }
                        Keys.onEscapePressed: text = ""
                        Component.onCompleted: forceActiveFocus()
                    }
                    Label {
                        anchors.centerIn: parent
                        visible: input.text === ""
                        text: pam.active ? "Verificando..." : root.error || "Senha"
                        color: root.error !== "" ? Theme.crit : Theme.dim
                    }
                }
            }
        }
    }
}
