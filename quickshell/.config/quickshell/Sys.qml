// Estado compartilhado entre as janelas: painel aberto, notificações e medidores do sistema.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Services.Notifications
import Quickshell.Services.Pipewire

Singleton {
    id: root

    // monitor principal = o externo; sem ele, a tela interna
    readonly property var mainScreen: Quickshell.screens.find(s => !s.name.startsWith("eDP")) ?? Quickshell.screens[0] ?? null
    property real workspacesWidth: 0 // largura da caixa de workspaces no monitor principal

    // ---- OSD: hypr/scripts/osd.sh chama qs ipc call ilha osd <texto> <0-100> <normal|critical>
    property bool osd: false
    property string osdText: ""
    property int osdValue: 0
    property bool osdCritical: false
    IpcHandler {
        target: "ilha"
        function osd(text: string, value: int, urgency: string): void {
            root.osdText = text;
            root.osdValue = Math.max(0, Math.min(100, value));
            root.osdCritical = urgency === "critical";
            root.osd = true;
            osdTimer.restart();
        }
    }
    Timer { id: osdTimer; interval: 1200; onTriggered: root.osd = false }

    property var controlsScreen: null // tela onde o painel está aberto; null = fechado

    // ---- notificações: popups somem, o histórico fica em server.trackedNotifications
    property var popups: []
    readonly property alias notifications: server.trackedNotifications
    function hidePopup(n) { popups = popups.filter(p => p !== n) }
    NotificationServer {
        id: server
        actionsSupported: true
        onNotification: n => {
            n.tracked = true;
            n.closed.connect(() => root.hidePopup(n));
            root.popups = [n, ...root.popups.filter(p => p !== n)];
            const all = server.trackedNotifications.values;
            if (all.length > 30) all[0].dismiss();
        }
    }

    // ---- áudio (o tracker é o que faz o volume chegar)
    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource
    PwObjectTracker { objects: [root.sink, root.source] }

    // ---- rede
    readonly property bool wired: Networking.devices.values.some(d => d.type === DeviceType.Wired && d.connected)
    readonly property bool wifi: Networking.devices.values.some(d => d.type === DeviceType.Wifi && d.connected)

    // ---- medidores
    property real ramUsed: 0 // GiB
    property real ramFrac: 0
    property int cpu: 0
    property var cpuPrev: [0, 0]
    property string gpuText: "GPU"
    property bool gpuCritical: false

    FileView {
        id: mem
        path: "/proc/meminfo"
        onLoaded: {
            const kb = k => Number(mem.text().match(new RegExp("^" + k + ":\\s+(\\d+)", "m"))[1]);
            const total = kb("MemTotal"), used = total - kb("MemAvailable");
            root.ramUsed = used / 1048576;
            root.ramFrac = used / total;
        }
    }
    FileView {
        id: stat
        path: "/proc/stat"
        onLoaded: {
            const f = stat.text().split("\n")[0].trim().split(/\s+/).slice(1, 9).map(Number);
            const total = f.reduce((a, b) => a + b, 0), idle = f[3] + f[4];
            const dt = total - root.cpuPrev[0], di = idle - root.cpuPrev[1];
            if (root.cpuPrev[0] > 0 && dt > 0) root.cpu = Math.round(100 * (1 - di / dt));
            root.cpuPrev = [total, idle];
        }
    }
    Timer { interval: 2000; running: true; repeat: true; onTriggered: { stat.reload(); mem.reload(); } }

    // mesmo script da Waybar: só a GPU que desenha a tela, sem acordar a NVIDIA
    Process {
        running: true
        command: [Quickshell.env("HOME") + "/.config/waybar/scripts/gpu.sh"]
        stdout: SplitParser {
            onRead: line => {
                const o = JSON.parse(line);
                root.gpuText = o.text;
                root.gpuCritical = o.class === "critical";
            }
        }
    }
}
