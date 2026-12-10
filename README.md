# dotfiles

Rice do Hyprland no estilo Macintosh System 6 invertido (escuro).

## Estrutura

- `hypr/`, `kitty/`, ...: pacotes do GNU Stow (espelham a home).
- `theme/palette.env`: fonte única de cores e fontes.
- `theme/templates/`: modelos que viram os arquivos de tema de cada app.

## Instalar

```sh
cd ~/dotfiles
theme/render.sh              # gera os arquivos de tema a partir da paleta
stow -t ~ hypr kitty         # cria os links em ~/.config
hyprctl reload
```

## Trocar cores ou fontes

Edite `theme/palette.env`, rode `theme/render.sh` e recarregue os apps.
