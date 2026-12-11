#!/usr/bin/env bash
# Gera os arquivos de tema de cada app a partir de palette.env.
# Cada templates/<caminho>.tmpl vira ~/dotfiles/<caminho> (mesma árvore do stow).
set -euo pipefail
cd "$(dirname "$0")"

set -a; . ./palette.env; set +a
# só substitui as variáveis da paleta, preservando outros "$" dos arquivos
vars=$(sed -n 's/^\([A-Z_][A-Z0-9_]*\)=.*/$\1/p' palette.env | tr '\n' ' ')

find templates -name '*.tmpl' | while read -r t; do
    out="../${t#templates/}"; out="${out%.tmpl}"
    mkdir -p "$(dirname "$out")"
    envsubst "$vars" < "$t" > "$out"
    echo "gerado: ${out#../}"
done

python3 ./gen-kvantum.py || true # recolore o KvFlat do pacote kvantum; não falha o render se não estiver instalado
python3 ./gen-icons.py || true # ícones monocromáticos em ~/.local/share/icons (derivados do breeze-dark; não versionados)
python3 ./gen-kde.py || true # esquema de cores KDE (texto do Dolphin); não versionado
python3 ./gen-cursor.py || true # cursor System6-cursor (seta sem perna + luva) em ~/.local/share/icons; não versionado

# apps KDE (Dolphin) escolhem o tema de ícones pelo kdeglobals, que o KDE reescreve: não é versionado
command -v kwriteconfig6 >/dev/null && kwriteconfig6 --file kdeglobals --group Icons --key Theme System6
command -v kwriteconfig6 >/dev/null && kwriteconfig6 --file kdeglobals --group UiSettings --key ColorScheme System6

# galculator reescreve a própria config ao sair, então ela não é versionada:
# só as cores/fontes do visor são ajustadas aqui (criando a config se ainda não existir).
g="${XDG_CONFIG_HOME:-$HOME/.config}/galculator/galculator.conf"
mkdir -p "$(dirname "$g")"
[ -f "$g" ] || printf '[general]\n' > "$g"
for kv in "display_bkg_color=\"#$BG\"" "display_result_color=\"#$FG\"" "display_stack_color=\"#$FG\"" \
          "display_module_active_color=\"#$FG\"" "display_module_inactive_color=\"#$LINE\"" \
          "display_result_font=\"$FONT_RETRO 26\"" "display_stack_font=\"$FONT_RETRO 11\"" \
          "display_module_font=\"$FONT_RETRO 9\""; do
    k=${kv%%=*}
    if grep -q "^$k=" "$g"; then sed -i "s|^$k=.*|$kv|" "$g"; else sed -i "/^\[general\]/a $kv" "$g"; fi
done
echo "ajustado: $g"
