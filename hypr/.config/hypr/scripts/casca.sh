#!/usr/bin/env bash
# Abre o Quickshell no lugar dos programas antigos; se ele sair de vez, os antigos voltam.
pkill -x waybar; pkill -x hyprpaper; pkill -x mako
systemctl --user stop hyprpolkitagent
qs
hyprctl version > /dev/null 2>&1 || exit 0 # fim da sessão: não há onde abrir nada
if [[ -e $XDG_RUNTIME_DIR/quickshell-bloqueado ]]; then # caiu com a tela bloqueada
    rm -f "$XDG_RUNTIME_DIR/quickshell-bloqueado"
    pidof hyprlock > /dev/null || hyprlock &
fi
systemctl --user start hyprpolkitagent
hyprpaper &
exec waybar
