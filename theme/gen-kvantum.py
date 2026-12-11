#!/usr/bin/env python3
"""Gera o tema Kvantum "System6" a partir do KvFlat (instalado com o pacote kvantum) e da paleta.
Chamado pelo render.sh, que exporta BG/FG/DIM/LINE/CRIT.
Recolore SVG e kvconfig por luminância para os 4 tons da paleta; qualquer cor saturada
(o azul de destaque do KvFlat) vira FG, o que dá a seleção invertida."""
import os, re, sys, pathlib

SRC = pathlib.Path("/usr/share/Kvantum/KvFlat")
OUT = pathlib.Path(__file__).resolve().parent.parent / "kvantum/.config/Kvantum/System6"
BG, FG, DIM, LINE, CRIT = (os.environ[k] for k in ("BG", "FG", "DIM", "LINE", "CRIT"))
if not SRC.exists():
    sys.exit(f"gen-kvantum: {SRC} não existe (instale o pacote kvantum); tema Kvantum não gerado")

def tone(h):
    r, g, b = (int(h[i:i + 2], 16) for i in (0, 2, 4))
    if max(r, g, b) - min(r, g, b) > 40:  # saturada: destaque
        return FG
    lum = (r + g + b) // 3
    return BG if lum < 0x40 else LINE if lum < 0x70 else DIM if lum < 0xa0 else FG

def recolor(text):
    # #rgb -> #rrggbb (o SVG usa abreviações como #555 e #fff)
    text = re.sub(r"#([0-9a-fA-F])([0-9a-fA-F])([0-9a-fA-F])\b", lambda m: "#" + "".join(c * 2 for c in m.groups()), text)
    text = re.sub(r"#([0-9a-fA-F]{6})\b", lambda m: "#" + tone(m.group(1)), text)
    return re.sub(r"\bwhite\b", "#" + FG, text)

OUT.mkdir(parents=True, exist_ok=True)
(OUT / "System6.svg").write_text(recolor((SRC / "KvFlat.svg").read_text()))

cfg = recolor((SRC / "KvFlat.kvconfig").read_text())
cfg = re.sub(r"^author=.*$", "author=dotfiles", cfg, flags=re.M)
cfg = re.sub(r"^comment=.*$", "comment=System 6 invertido, gerado de theme/palette.env", cfg, flags=re.M)
cfg = re.sub(r"^(menu_shadow_depth|tooltip_shadow_depth)=.*$", r"\1=0", cfg, flags=re.M)  # sem sombra suave
# paleta base: fundo preto, texto claro, seleção invertida
overrides = {
    "window.color": BG, "base.color": BG, "alt.base.color": BG, "button.color": BG,
    "light.color": LINE, "mid.light.color": LINE, "dark.color": BG, "mid.color": LINE,
    "highlight.color": FG, "inactive.highlight.color": DIM,
    "text.color": FG, "window.text.color": FG, "button.text.color": FG,
    "disabled.text.color": DIM, "tooltip.text.color": FG, "highlight.text.color": BG,
    "link.color": FG, "link.visited.color": DIM,
}
for k, v in overrides.items():
    cfg = re.sub(rf"^{re.escape(k)}=.*$", f"{k}=#{v}", cfg, flags=re.M)
(OUT / "System6.kvconfig").write_text(cfg)
print("gerado: kvantum/.config/Kvantum/System6")

