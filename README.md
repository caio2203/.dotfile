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
stow -t ~ hypr kitty fonts fontconfig   # cria os links em ~/.config e ~/.local/share/fonts
fc-cache -f
hyprctl reload
```

## Trocar cores ou fontes

Edite `theme/palette.env`, rode `theme/render.sh` e recarregue os apps.

## Versionamento

- `main` só recebe etapas testadas e aprovadas; cada uma ganha uma tag (`etapa-0`, `etapa-1`, ...).
- O trabalho de cada etapa acontece num branch próprio (`etapa-N-nome`) e entra na `main` só depois de aprovado.
- Como o stow aponta para este diretório, trocar de branch ou tag muda a configuração em uso.

### Reverter

```sh
cd ~/dotfiles
git switch main                 # descarta a etapa em andamento (branch fica guardado)
git checkout etapa-0            # ou volta a uma etapa anterior (modo "detached")
theme/render.sh && hyprctl reload
git switch main                 # volta ao estado atual
```
