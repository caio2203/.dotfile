// Launcher (Super+R), energia (Super+M) e captura (Super+Shift+S), abertos por: qs ipc call menu aplicativos|energia|captura
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: win
    property string mode: "" // "", apps, power, confirm, capture
    property string pending: "" // ação de energia esperando confirmação
    readonly property bool apps: mode === "apps"

    function show(m) {
        screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0];
        input.text = "";
        mode = m;
        list.currentIndex = 0;
        input.forceActiveFocus();
    }
    function plain(s) { return s.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase() }

    readonly property var items: {
        if (mode === "power") return ["Bloquear", "Suspender", "Sair", "Reiniciar", "Desligar"].map(n => ({ name: n }));
        if (mode === "confirm") return [{ name: "Cancelar" }, { name: pending }]; // Enter sem querer não faz nada
        if (mode === "capture") return ["Recorte", "Janela", "Monitor", "Todas as telas"].map(n => ({ name: n }));
        if (mode !== "apps") return [];
        const q = plain(input.text.trim()), uses = a => usage.count[a.id] ?? 0;
        const rank = a => plain(a.name).startsWith(q) ? 0 : plain(a.name).includes(q) ? 1 : 2;
        return DesktopEntries.applications.values
            .filter(a => !a.noDisplay && plain([a.name, a.genericName, ...a.keywords].join(" ")).includes(q))
            .sort((a, b) => (q ? rank(a) - rank(b) : 0) || uses(b) - uses(a) || a.name.localeCompare(b.name));
    }
    onItemsChanged: list.currentIndex = 0

    function choose(item) {
        if (!item) return;
        if (mode === "apps") {
            usage.count = Object.assign({}, usage.count, { [item.id]: (usage.count[item.id] ?? 0) + 1 });
            usageFile.writeAdapter();
            if (item.runInTerminal) Quickshell.execDetached(["ghostty", "-e", ...item.command]);
            else item.execute();
        } else if (mode === "power" && ["Sair", "Reiniciar", "Desligar"].includes(item.name)) {
            pending = item.name;
            mode = "confirm";
            return;
        } else if (mode === "capture") {
            Quickshell.execDetached([Quickshell.env("HOME") + "/.config/hypr/scripts/screenshot.sh", item.name]);
        } else if (item.name !== "Cancelar") {
            // com argumento, o script executa direto (o menu e a confirmação já foram aqui)
            Quickshell.execDetached([Quickshell.env("HOME") + "/.config/hypr/scripts/powermenu.sh", item.name]);
        }
        mode = "";
    }

    // aplicativos mais usados primeiro
    FileView {
        id: usageFile
        path: Quickshell.statePath("uso-aplicativos.json")
        printErrors: false // não existe na primeira vez
        JsonAdapter { id: usage; property var count: ({}) }
    }

    IpcHandler {
        target: "menu"
        function aplicativos(): void { win.apps ? win.mode = "" : win.show("apps") }
        function captura(): void { win.mode === "capture" ? win.mode = "" : win.show("capture") }
        function energia(): void { win.mode === "power" ? win.mode = "" : win.show("power") }
    }

    WlrLayershell.namespace: "menu"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    visible: mode !== ""

    MouseArea { anchors.fill: parent; onClicked: win.mode = "" }

    Box {
        anchors.centerIn: parent
        width: win.apps ? 420 : 300
        height: list.y + list.height + 9
        MouseArea { anchors.fill: parent } // clique dentro não fecha

        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 4
            text: win.apps ? "Aplicativos" : win.mode === "power" ? "Energia" : win.mode === "capture" ? "Captura de tela"
                : ({ Sair: "Encerrar a sessão?", Reiniciar: "Reiniciar o computador?", Desligar: "Desligar o computador?" })[win.pending] ?? ""
        }
        Rectangle { y: 21; width: parent.width; height: 1; color: Theme.fg }

        Rectangle {
            x: 8; y: 30
            width: parent.width - 16; height: 23
            visible: win.apps
            color: Theme.bg
            border.color: Theme.fg
        }
        TextInput {
            id: input
            x: 15; y: 34
            width: parent.width - 30
            opacity: win.apps ? 1 : 0 // nos outros menus só recebe as teclas
            readOnly: !win.apps
            clip: true
            color: Theme.fg
            selectionColor: Theme.fg
            selectedTextColor: Theme.bg
            font.family: Theme.font
            font.pixelSize: 12
            Keys.onEscapePressed: win.mode = ""
            Keys.onUpPressed: list.decrementCurrentIndex()
            Keys.onDownPressed: list.incrementCurrentIndex()
            Keys.onTabPressed: list.incrementCurrentIndex()
            Keys.onReturnPressed: win.choose(win.items[list.currentIndex])
            Keys.onEnterPressed: win.choose(win.items[list.currentIndex])
        }

        ListView {
            id: list
            x: 8; y: win.apps ? 61 : 30
            width: parent.width - 16
            height: 21 * (win.apps ? 8 : win.items.length)
            clip: true
            model: win.items
            highlightMoveDuration: 0
            keyNavigationWraps: true
            boundsBehavior: Flickable.StopAtBounds
            delegate: Rectangle {
                id: entry
                required property var modelData
                required property int index
                width: list.width; height: 21
                color: ListView.isCurrentItem ? Theme.fg : Theme.bg
                Label {
                    x: 6
                    width: parent.width - 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: entry.modelData.name
                    color: entry.ListView.isCurrentItem ? Theme.bg : Theme.fg
                }
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    onPositionChanged: list.currentIndex = entry.index
                    onClicked: win.choose(entry.modelData)
                }
            }
        }
    }
}
