// Agente de pareamento: conversa com o bluetoothctl (do próprio BlueZ) para códigos e PINs.
// O Quickshell não tem um agente próprio.
import QtQuick
import Quickshell.Io

Process {
    id: root
    property string question: "" // texto para a pessoa; vazio = nada pendente
    property string kind: ""     // confirm (sim/não), input (digitar), info (só mostrar)
    property string buffer: ""

    function answer(text) {
        write(text + "\n");
        clear();
    }
    function clear() { question = ""; kind = ""; buffer = ""; }

    command: ["bluetoothctl", "--agent", "KeyboardDisplay"]
    stdinEnabled: true
    onStarted: { clear(); write("default-agent\n"); }
    onExited: clear()

    stdout: SplitParser {
        splitMarker: "" // o prompt não termina em quebra de linha
        onRead: data => {
            root.buffer = (root.buffer + data).replace(/\x1b\[[0-9;?]*[A-Za-z]/g, "").replace(/[\x01\x02\r]/g, "").slice(-400);
            const b = root.buffer;
            let m;
            if (/Request cancell?ed/i.test(b)) root.clear();
            else if ((m = b.match(/Confirm passkey (\d+) \(yes\/no\):\s*$/))) { root.kind = "confirm"; root.question = "O código é " + m[1] + "?"; }
            else if (/Enter PIN code:\s*$/.test(b)) { root.kind = "input"; root.question = "PIN do aparelho"; }
            else if (/Enter passkey \([^)]*\):\s*$/.test(b)) { root.kind = "input"; root.question = "Código do aparelho"; }
            else if (/Accept pairing[^\n]*\(yes\/no\):\s*$/.test(b)) { root.kind = "confirm"; root.question = "Aceitar o pareamento?"; }
            else if (/Authorize service [^\n]*\(yes\/no\):\s*$/.test(b)) { root.kind = "confirm"; root.question = "Permitir a conexão?"; }
            else if ((m = b.match(/\[agent\]\s*(?:Passkey|PIN code):\s*(\w+)/))) { root.kind = "info"; root.question = "Digite no aparelho: " + m[1]; root.buffer = ""; }
        }
    }
}
