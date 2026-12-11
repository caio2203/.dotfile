#!/usr/bin/env python3
"""Gera o esquema de cores KDE "System6" em ~/.local/share/color-schemes/System6.colors.
Apps KDE (Dolphin) não usam a paleta do Qt/Kvantum para o texto dos itens, da lateral, da barra de status etc.:
usam o esquema que o KColorSchemeManager carrega do grupo [UiSettings] ColorScheme do kdeglobals (o render.sh
grava isso com kwriteconfig6). Sem ele, o Dolphin cai no Breeze claro: texto #232629 sobre fundo preto.
Chamado pelo render.sh (exporta BG/FG/DIM/CRIT). Não é versionado: é gerado da paleta."""
import os, pathlib

BG, FG, DIM, CRIT = (os.environ[k] for k in ("BG", "FG", "DIM", "CRIT"))
OUT = pathlib.Path(os.environ.get("XDG_DATA_HOME", pathlib.Path.home() / ".local/share")) / "color-schemes/System6.colors"

def rgb(h): return ",".join(str(int(h[i:i + 2], 16)) for i in (0, 2, 4))

def group(name, bg, fg):
    return (f"[Colors:{name}]\nBackgroundNormal={rgb(bg)}\nBackgroundAlternate={rgb(bg)}\n"
            f"DecorationFocus={rgb(fg)}\nDecorationHover={rgb(fg)}\nForegroundActive={rgb(fg)}\n"
            f"ForegroundInactive={rgb(DIM)}\nForegroundLink={rgb(fg)}\nForegroundNegative={rgb(CRIT)}\n"
            f"ForegroundNeutral={rgb(fg)}\nForegroundNormal={rgb(fg)}\nForegroundPositive={rgb(fg)}\n"
            f"ForegroundVisited={rgb(DIM)}\n\n")

text = "[General]\nName=System6\nColorScheme=System6\n\n"
for name in ("Button", "View", "Window", "Header", "Complementary", "Tooltip"):
    text += group(name, BG, FG)
text += group("Selection", FG, BG)  # seleção invertida

OUT.parent.mkdir(parents=True, exist_ok=True)
OUT.write_text(text)
print(f"gerado: {OUT}")
