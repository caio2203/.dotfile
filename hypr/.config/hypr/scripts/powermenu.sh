#!/usr/bin/env bash
# Menu de energia (Super+M), no estilo do launcher (rofi). Reiniciar, desligar e sair pedem confirmação,
# com "Cancelar" como primeira opção (Enter sem querer não faz nada).

menu() { # $1 = título, $2 = nº de linhas; as opções vêm do stdin
    rofi -dmenu -no-custom -i -theme-str "textbox-title { str: \"$1\"; } inputbar { enabled: false; } listview { lines: $2; padding: 8px; } window { width: 300px; }"
}

confirm() { # $1 = pergunta, $2 = rótulo da ação
    [[ $(printf '%s\n' "Cancelar" "$2" | menu "$1" 2) == "$2" ]]
}

choice=$(printf '%s\n' "Bloquear" "Suspender" "Sair" "Reiniciar" "Desligar" | menu "Energia" 5) || exit 0

case $choice in
    Bloquear)  loginctl lock-session ;;
    Suspender) systemctl suspend ;; # o hypridle bloqueia a tela antes de dormir
    Sair)      confirm "Encerrar a sessão?" "Sair" &&
                   { command -v hyprshutdown > /dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'; } ;;
    Reiniciar) confirm "Reiniciar o computador?" "Reiniciar" && systemctl reboot ;;
    Desligar)  confirm "Desligar o computador?" "Desligar" && systemctl poweroff ;;
esac

exit 0 # cancelar não é erro
