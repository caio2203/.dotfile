#!/usr/bin/env bash
# Gerado por ~/dotfiles/theme/render.sh a partir de palette.env. Não edite aqui.
# Captura de tela estilo Windows (Super+Shift+S):
# escolhe o modo, congela a tela, copia para a área de transferência e salva em ~/Imagens/Capturas de tela

dir="$(xdg-user-dir PICTURES)/Capturas de tela"
mkdir -p "$dir"
file="$dir/$(date +%Y-%m-%d_%H-%M-%S).png"

# menu: o do Quickshell chama este script de novo com o modo escolhido; sem ele, um igual no rofi
if [[ -n $1 ]]; then
    choice=$1
elif qs ipc call menu captura > /dev/null 2>&1; then
    exit 0
else
    choice=$(printf '%s\n' "Recorte" "Janela" "Monitor" "Todas as telas" |
        rofi -dmenu -no-custom -i -theme-str 'textbox-title { str: "Captura de tela"; } inputbar { enabled: false; } listview { lines: 4; padding: 8px; } window { width: 300px; }') || exit 0
fi
# Com a NVIDIA o Hyprland desenha o cursor na própria imagem da tela e o grim o captura junto: esconde até capturar
cursor_hidden() { hyprctl dispatch "function() hl.config({ cursor = { invisible = $1 } }) end" > /dev/null; }
trap 'cursor_hidden false' EXIT
cursor_hidden true
sleep 0.3 # deixa o menu e o cursor sumirem antes de capturar

# seleção do slurp: fora da área escurecido, contorno de 1px na cor do texto, medidas em ChicagoFLF
slurp_opts=(-b "#00000099" -c "#e6e6e6ff" -s "#00000000" -B "#e6e6e633" -w 1 -F "ChicagoFLF")

# Captura tudo ANTES de congelar: a mira do hyprpicker fica de fora
full=$(mktemp --suffix=.png)
grim "$full" || exit 1
cursor_hidden false # a mira precisa aparecer para escolher a área

# Congela a tela enquanto escolhe a área (como no Windows)
hyprpicker -r -z &
freeze=$!
trap 'cursor_hidden false; kill $freeze 2>/dev/null; rm -f "$full"' EXIT
sleep 0.1

case "$choice" in
    Recorte)
        geom=$(slurp "${slurp_opts[@]}" -d) || exit 0 ;;
    Janela)
        # clique na janela: só as visíveis nos workspaces ativos de cada monitor
        ws=$(hyprctl monitors -j | jq -c '[.[].activeWorkspace.id]')
        geom=$(hyprctl clients -j | jq -r --argjson ws "$ws" \
            '.[] | select(.mapped and (.hidden | not) and (.workspace.id | IN($ws[])))
                 | "\(.at[0]),\(.at[1]) \(.size[0])x\(.size[1])"' | slurp "${slurp_opts[@]}" -r) || exit 0 ;;
    Monitor)
        geom=$(slurp "${slurp_opts[@]}" -o -r) || exit 0 ;; # clique no monitor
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
