# dotfiles

Rice do Hyprland no estilo Macintosh System 6 invertido (escuro).

![Área de trabalho: papel de parede em ASCII, barra e caixa de música](screenshots/desktop.png)

![Ghostty com fastfetch, Dolphin e calculadora](screenshots/janelas.png)

| Aplicativos | Controles |
|---|---|
| ![Menu de aplicativos](screenshots/launcher.png) | ![Painel de som, Bluetooth, rede e desempenho](screenshots/controles.png) |
| **Neovim** | **Bloqueio** |
| ![Neovim com o tema do sistema](screenshots/nvim.png) | ![Tela de bloqueio](screenshots/bloqueio.png) |

## Estrutura

- `hypr/`, `kitty/`, ...: pacotes do GNU Stow (espelham a home).
- `theme/palette.env`: fonte única de cores e fontes.
- `theme/templates/`: modelos que viram os arquivos de tema de cada app.

## Instalar

Pacotes (Fedora): `hyprland waybar mako rofi hyprlock hypridle hyprpaper hyprpolkitagent ghostty tmux oh-my-posh swayimg galculator
adw-gtk3-theme qt6ct kvantum breeze-icon-theme slurp grim hyprpicker wl-clipboard brightnessctl playerctl quickshell fastfetch kitty-kitten` (`kitty-kitten` anima o logo do fastfetch; `quickshell` vem do COPR `lionheartp/Hyprland`).

```sh
cd ~/dotfiles
theme/render.sh              # gera temas, ícones e cursor a partir da paleta (ver abaixo)
stow -t ~ hypr ghostty tmux ohmyposh waybar quickshell mako rofi gtk swayimg kvantum qt6ct fonts fontconfig fastfetch
mkdir -p ~/.config/systemd/user && stow --no-folding -t ~ systemd   # o systemd não lê drop-ins em pasta-link
sudo install -Dm644 system/etc/systemd/logind.conf.d/lid.conf /etc/systemd/logind.conf.d/lid.conf && sudo systemctl kill -s HUP systemd-logind   # tampa fechada não suspende
sudo install -Dm644 system/etc/udev/rules.d/90-teclado-acorda.rules /etc/udev/rules.d/90-teclado-acorda.rules && sudo udevadm control --reload   # teclado do notebook acorda da suspensão
systemctl --user daemon-reload
fc-cache -f
gsettings set org.gnome.desktop.interface gtk-theme 'adw-gtk3-dark'
gsettings set org.gnome.desktop.interface icon-theme 'System6'
gsettings set org.gnome.desktop.interface cursor-theme 'System6-cursor'
hyprctl reload               # e relogue: variáveis de ambiente (Qt, cursor, GPU) só valem no login
```

O prompt usa o tema `system6` do oh-my-posh: no `~/.zshrc`, `eval "$(oh-my-posh init zsh --config ~/.config/oh-my-posh/themes/system6.json)"`.

O `render.sh` também grava `Theme=System6` e `[UiSettings] ColorScheme=System6` no `kdeglobals` (o esquema `~/.local/share/color-schemes/System6.colors` é o que dá cor ao texto do Dolphin; sem ele cai no Breeze claro) e ajusta o visor do galculator (apps que reescrevem a
própria config, por isso esses arquivos não são versionados).

## Escolha da GPU

Na tomada e com o HDMI conectado, o `hyprland.lua` usa a NVIDIA como GPU principal (o HDMI está ligado nela); fora
disso, a Intel. A decisão é tomada no login: para voltar à Intel, desconecte o HDMI e relogue, ou crie
`~/.config/hypr/forcar-intel`.

## Atalhos

`Super+R` launcher, `Super+L` bloqueia, `Super+M` menu de energia, `Super+Shift+S` captura de tela, `Super+T` terminal,
`Super+E` arquivos, `Super+1..4` workspaces (a tela interna fica com o 5 quando há HDMI). Teclas de volume, microfone e
brilho mostram um OSD (`hypr/scripts/osd.sh`) no relógio.

## Quickshell

`quickshell/` é a casca do desktop, num processo só:

- barra (`Bar.qml`): workspaces à esquerda e medidores à direita;
- relógio (`Clock.qml`): data e hora no centro, com calendário ao passar o mouse; vira OSD de volume e brilho;
- música (`Music.qml`): Spotify ao lado dos workspaces; clique abre a janela com capa e controles;
- notificações (`Popups.qml`): clique executa a ação, botão direito descarta; o histórico fica no painel de controles;
- menus (`Menus.qml`): aplicativos (`Super+R`), energia (`Super+M`) e captura de tela (`Super+Shift+S`);
- papel de parede (`Wallpaper.qml`) e pedido de senha de administrador (`Polkit.qml`);
- painel de controles (`Controls.qml`): som, Bluetooth, rede, desempenho e histórico. Abre no clique dos medidores ou com
  `qs ipc call controles alternar`. "Perfis" mostra os perfis de cada placa de som (via `pw-dump` e `wpctl`); botão direito
  num aparelho ou rede salva oferece esquecer. Códigos e PINs de pareamento passam pelo `bluetoothctl` (`BtAgent.qml`).
  VPN, IP fixo e Wi-Fi corporativo ficam no `nmcli`.

### Voltar para Waybar, mako, rofi, hyprpaper e hyprpolkitagent

As configs antigas continuam instaladas como reserva. `qs kill` encerra o Quickshell e a Waybar, o hyprpaper e o
hyprpolkitagent abrem no lugar; o mako volta na próxima notificação e os atalhos passam a usar o rofi. Para retornar:
`hyprctl dispatch 'hl.dsp.exec_cmd("~/.config/hypr/scripts/casca.sh")'`.

### Bloqueio

`Super+L` e a suspensão passam pelo hypridle, que chama `hypr/scripts/lock.sh`: bloqueia pelo Quickshell (`Lock.qml`) e, se
ele não confirmar em 2 s, pelo hyprlock. O hypridle continua porque segura a suspensão até a tela estar bloqueada, mesmo com o
Quickshell fora do ar.

## Gerado e não versionado

`theme/render.sh` produz, além dos arquivos versionados (cada `templates/*.tmpl` vira um arquivo no pacote):
`~/.local/share/icons/System6` (ícones monocromáticos a partir do Breeze Dark) e `System6-cursor` (ver abaixo).

## Cursor (gerado, não versionado)

`theme/gen-cursor.py` monta o tema `System6-cursor` com os cursores originais do Mac clássico, lidos de um clone local
(arte da Apple, sem licença declarada, por isso não fica neste repositório):

```sh
git clone https://github.com/zenwheel/classic-mac-cursors ~/.local/src/classic-mac-cursors
theme/render.sh        # gera ~/.local/share/icons/System6-cursor
hyprctl setcursor System6-cursor 32   # 32 = 2x; 16 = tamanho original
```

## Trocar cores ou fontes

Edite `theme/palette.env`, rode `theme/render.sh` e recarregue os apps.

## Versionamento

- Depois de clonar, ative o hook que confere as mensagens de commit: `git config core.hooksPath .githooks`.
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
