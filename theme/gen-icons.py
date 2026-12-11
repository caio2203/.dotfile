#!/usr/bin/env python3
"""Gera o tema de ícones monocromático "System6" em ~/.local/share/icons/System6.
Recolore, por luminância, os ícones coloridos (pastas, tipos de arquivo, dispositivos, emblemas) do
Breeze Dark para os 4 tons da paleta. Os demais ícones vêm por herança (breeze-dark, Adwaita, hicolor).
Chamado pelo render.sh (que exporta BG/FG/DIM/LINE); não é versionado: é derivado do pacote instalado."""
import os, re, shutil, sys, pathlib

SRC = pathlib.Path("/usr/share/icons/breeze-dark")
OUT = pathlib.Path(os.environ.get("XDG_DATA_HOME", pathlib.Path.home() / ".local/share")) / "icons/System6"
CATS = ("places", "mimetypes", "devices", "emblems")
BG, FG, DIM, LINE = (os.environ[k] for k in ("BG", "FG", "DIM", "LINE"))
if not SRC.exists():
    sys.exit(f"gen-icons: {SRC} não existe (pacote breeze-icon-theme); tema de ícones não gerado")

def tone(h):
    r, g, b = (int(h[i:i + 2], 16) for i in (0, 2, 4))
    lum = (30 * r + 59 * g + 11 * b) // 100  # luminância percebida: o azul vira cinza médio, não branco
    return BG if lum < 0x28 else LINE if lum < 0x70 else DIM if lum < 0xb0 else FG

def recolor(text):
    text = re.sub(r"#([0-9a-fA-F])([0-9a-fA-F])([0-9a-fA-F])\b", lambda m: "#" + "".join(c * 2 for c in m.groups()), text)
    return re.sub(r"#([0-9a-fA-F]{6})\b", lambda m: "#" + tone(m.group(1)), text)

if OUT.exists():
    shutil.rmtree(OUT)
n = 0
for cat in CATS:
    for src in SRC.glob(f"{cat}/*"):  # places/22, places/64, ...
        for f in src.iterdir():
            dst = OUT / f.relative_to(SRC)
            dst.parent.mkdir(parents=True, exist_ok=True)
            if f.is_symlink():
                dst.symlink_to(os.readlink(f))
            elif f.suffix == ".svg":
                dst.write_text(recolor(f.read_text()))
                n += 1

# index.theme: só as pastas copiadas, herdando o resto
idx = (SRC / "index.theme").read_text()
head, *sections = re.split(r"(?m)^(?=\[)", idx)
keep = [s for s in sections if any(s.startswith(f"[{c}/") for c in CATS)]
dirs = ",".join(re.match(r"\[(.*?)\]", s).group(1) for s in keep)
name = "[Icon Theme]\nName=System6\nComment=Breeze Dark em tons da paleta (gerado por gen-icons.py)\n"
name += "Inherits=breeze-dark,Adwaita,hicolor\n" + f"Directories={dirs}\n\n"
(OUT / "index.theme").write_text(name + "".join(keep))
print(f"gerado: {OUT} ({n} SVGs)")
