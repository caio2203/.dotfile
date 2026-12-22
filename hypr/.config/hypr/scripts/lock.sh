#!/usr/bin/env bash
# Bloqueia a tela pelo Quickshell; se ele não confirmar em 2 s, usa o hyprlock. Chamado pelo hypridle.
if timeout 1 qs ipc call bloqueio bloquear > /dev/null 2>&1; then
    for _ in {1..20}; do
        [[ $(timeout 1 qs ipc call bloqueio estado 2>/dev/null) == true ]] && exit 0
        sleep 0.1
    done
fi
rm -f "$XDG_RUNTIME_DIR/quickshell-bloqueado" # quem manda agora é o hyprlock
pidof hyprlock > /dev/null || exec hyprlock
