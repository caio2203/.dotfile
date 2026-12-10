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
