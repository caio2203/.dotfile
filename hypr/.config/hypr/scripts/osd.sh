#!/usr/bin/env bash
# Teclas de volume, microfone e brilho + OSD (notificação do mako com barra de progresso).
# Uso: osd.sh vol-up|vol-down|vol-mute|mic-mute|bri-up|bri-down
# Quem mostra é o relógio do Quickshell; se ele não estiver rodando, cai no mako (seção [app-name=osd], theme/templates/mako).
# Cada tecla substitui o OSD anterior.
id_file="${XDG_RUNTIME_DIR:-/tmp}/osd-id"

osd() { # $1 = texto, $2 = valor 0-100, $3 = urgência (normal|critical: borda vermelha)
    qs ipc call ilha osd "$1" "$2" "${3:-normal}" > /dev/null 2>&1 && return
    local id
    id=$(notify-send -a osd -p -r "$(cat "$id_file" 2>/dev/null || echo 0)" -u "${3:-normal}" -h "int:value:$2" "$1")
    echo "$id" > "$id_file"
}

sink_osd() {
    local out vol
    out=$(wpctl get-volume @DEFAULT_AUDIO_SINK@) # "Volume: 0.45" ou "Volume: 0.45 [MUTED]"
    vol=$(awk '{printf "%d", $2 * 100 + 0.5}' <<< "$out")
    if [[ $out == *MUTED* ]]; then osd "Mudo" 0 critical; else osd "Volume $vol%" "$vol"; fi
}

case $1 in
    vol-up)   wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+; wpctl set-mute @DEFAULT_AUDIO_SINK@ 0; sink_osd ;;
    vol-down) wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-; sink_osd ;;
    vol-mute) wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle; sink_osd ;;
    mic-mute)
        wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle
        if [[ $(wpctl get-volume @DEFAULT_AUDIO_SOURCE@) == *MUTED* ]]; then osd "Microfone mudo" 0 critical; else osd "Microfone ligado" 100; fi ;;
    bri-up|bri-down)
        brightnessctl -e4 -n2 set "5%$([[ $1 == bri-up ]] && echo + || echo -)" > /dev/null
        osd "Brilho $(brightnessctl -m | cut -d, -f4)" "$(brightnessctl -m | cut -d, -f4 | tr -d %)" ;;
    *) echo "uso: $0 vol-up|vol-down|vol-mute|mic-mute|bri-up|bri-down" >&2; exit 1 ;;
esac
