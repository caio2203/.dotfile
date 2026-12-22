#!/usr/bin/env bash
# Menu de energia (Super+M): abre o do Quickshell ou, sem ele, um igual no rofi. Uso: powermenu.sh [ação]
# Reiniciar, desligar e sair pedem confirmação,
# com "Cancelar" como primeira opção (Enter sem querer não faz nada).

menu() { # $1 = título, $2 = nº de linhas; as opções vêm do stdin
    rofi -dmenu -no-custom -i -theme-str "textbox-title { str: \"$1\"; } inputbar { enabled: false; } listview { lines: $2; padding: 8px; } window { width: 300px; }"
}

confirm() { # $1 = pergunta, $2 = rótulo da ação
    [[ $(printf '%s\n' "Cancelar" "$2" | menu "$1" 2) == "$2" ]]
}

if [[ -n $1 ]]; then # chamado pelo menu do Quickshell, que já pediu a confirmação
    choice=$1
    confirm() { true; }
elif qs ipc call menu energia > /dev/null 2>&1; then
    exit 0
else # reserva: rofi
    choice=$(printf '%s\n' "Bloquear" "Suspender" "Sair" "Reiniciar" "Desligar" | menu "Energia" 5) || exit 0
fi

# Sair/reiniciar/desligar passam pelo hyprshutdown: ele fecha os apps com calma, sai do Hyprland e só então roda o
# comando final. Sem ele, os programas perdem o compositor de repente e travam (portais, hyprpaper), e o systemd
# marca as unidades como falhas no login seguinte.
leave() { # $1 = texto na tela, $2 = comando final (vazio = só encerrar a sessão)
    if command -v hyprshutdown > /dev/null 2>&1; then
        hyprshutdown -t "$1" ${2:+-p "$2"}
    elif [[ -n $2 ]]; then
        sh -c "$2"
    else
        hyprctl dispatch 'hl.dsp.exit()'
    fi
}

case $choice in
    Bloquear)  loginctl lock-session ;;
    Suspender) systemctl suspend ;; # o hypridle bloqueia a tela antes de dormir
    Sair)      confirm "Encerrar a sessão?" "Sair" && leave "Saindo..." "" ;;
    Reiniciar) confirm "Reiniciar o computador?" "Reiniciar" && leave "Reiniciando..." "systemctl reboot" ;;
    Desligar)  confirm "Desligar o computador?" "Desligar" && leave "Desligando..." "systemctl poweroff" ;;
esac

exit 0 # cancelar não é erro
