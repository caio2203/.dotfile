#!/usr/bin/env bash
# Captura de tela estilo Windows (Super+Shift+S):
# escolhe o modo, congela a tela, copia para a área de transferência e salva em ~/Imagens/Capturas de tela

dir="$(xdg-user-dir PICTURES)/Capturas de tela"
mkdir -p "$dir"
file="$dir/$(date +%Y-%m-%d_%H-%M-%S).png"

choice=$(printf '%s\n' "Recorte" "Janela" "Monitor" "Todas as telas" |
    wofi --dmenu --prompt "Captura de tela" --lines 5 --width 300 --cache-file /dev/null) || exit 0
sleep 0.3 # deixa o menu sumir antes de capturar

# Captura tudo ANTES de congelar: o grim não inclui o cursor, e a mira do hyprpicker fica de fora
full=$(mktemp --suffix=.png)
grim "$full" || exit 1

# Congela a tela enquanto escolhe a área (como no Windows)
hyprpicker -r -z &
freeze=$!
trap 'kill $freeze 2>/dev/null; rm -f "$full"' EXIT
sleep 0.1

case "$choice" in
    Recorte)
        geom=$(slurp -d) || exit 0 ;;
    Janela)
        # clique na janela: só as visíveis nos workspaces ativos de cada monitor
        ws=$(hyprctl monitors -j | jq -c '[.[].activeWorkspace.id]')
        geom=$(hyprctl clients -j | jq -r --argjson ws "$ws" \
            '.[] | select(.mapped and (.hidden | not) and (.workspace.id | IN($ws[])))
                 | "\(.at[0]),\(.at[1]) \(.size[0])x\(.size[1])"' | slurp -r) || exit 0 ;;
    Monitor)
        geom=$(slurp -o -r) || exit 0 ;; # clique no monitor
    "Todas as telas")
        geom="" ;;
    *) exit 0 ;;
esac

kill $freeze 2>/dev/null

if [ -n "$geom" ]; then
    # recorta a área escolhida ("x,y LxA") da captura completa, que começa no canto superior esquerdo do layout
    # nota: assume escala 1 em todos os monitores; com escala fracionária, multiplicar as coordenadas
    read -r ox oy < <(hyprctl monitors -j | jq -r '"\(min_by(.x).x) \(min_by(.y).y)"')
    IFS=', x' read -r gx gy gw gh <<< "$geom"
    magick "$full" -crop "${gw}x${gh}+$((gx - ox))+$((gy - oy))" +repage "$file" || exit 1
else
    cp "$full" "$file"
fi
wl-copy --type image/png < "$file"
notify-send -i "$file" "Captura de tela" "Copiada e salva em $file"
