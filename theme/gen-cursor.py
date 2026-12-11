#!/usr/bin/env python3
"""Gera o tema de cursor "System6-cursor" em ~/.local/share/icons/System6-cursor (formato Xcursor).
Seta clássica sem a "perninha" e a luva de dedo apontando; branco com contorno preto, pixelados.
Os outros cursores (texto, redimensionar...) vêm do Adwaita por herança.
Chamado pelo render.sh (exporta BG/FG). Não é versionado: é gerado da paleta.
Uso para prévia: gen-cursor.py --preview ARQUIVO.png"""
import os, struct, sys, pathlib
from PIL import Image, ImageDraw

BG, FG = os.environ["BG"], os.environ["FG"]
OUT = pathlib.Path(os.environ.get("XDG_DATA_HOME", pathlib.Path.home() / ".local/share")) / "icons/System6-cursor"
SCALES = {24: 2, 32: 3, 48: 4}  # tamanho nominal do Xcursor -> ampliação inteira (pixel art nítida)

def rgb(h): return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))

# ---- desenhos em 1x: conjunto de pixels do corpo + pixels internos escuros + ponto ativo ----
def arrow():
    im = Image.new("L", (10, 13), 0)
    ImageDraw.Draw(im).polygon([(0, 0), (0, 12), (3, 9), (8, 9)], fill=255)  # ponta + asas, sem perna
    body = {(x, y) for y in range(im.height) for x in range(im.width) if im.getpixel((x, y))}
    return body, set(), (0, 0)

HAND = """
......XX........
.....XXXX.......
.....XXXX.......
.....XXXX.......
.....XXXX.......
.....XXXXXXX....
.....XXXXXXXXX..
..XX.XXXXXXXXXX.
.XXXXXXXXXXXXXX.
.XXXXXXXXXXXXXX.
..XXXXXXXXXXXXX.
...XXXXXXXXXXXX.
...XXXXXXXXXXX..
....XXXXXXXXXX..
....XXXXXXXXX...
.....XXXXXXXX...
""".strip().split("\n")
HAND_LINES = {(8, 6), (8, 7), (10, 7), (10, 8), (12, 8)}  # separações dos dedos dobrados

def hand():
    body = {(x, y) for y, row in enumerate(HAND) for x, c in enumerate(row) if c == "X"}
    return body, HAND_LINES, (6, 0)

def render(body, lines, hot, scale):
    """Corpo FG com contorno BG de 1px (8 vizinhos), ampliado por `scale`."""
    pad = 1
    outline = {(x + dx, y + dy) for x, y in body for dx in (-1, 0, 1) for dy in (-1, 0, 1)} - body
    w = max(x for x, _ in body | outline) + 1 + pad
    h = max(y for _, y in body | outline) + 1 + pad
    px = {}
    for x, y in outline: px[(x + pad, y + pad)] = rgb(BG)
    for x, y in body: px[(x + pad, y + pad)] = rgb(FG)
    for x, y in lines: px[(x + pad, y + pad)] = rgb(BG)
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    for (x, y), c in px.items(): im.putpixel((x, y), c + (255,))
    im = im.resize((w * scale, h * scale), Image.NEAREST)
    return im, ((hot[0] + pad) * scale, (hot[1] + pad) * scale)

def xcursor(frames):
    """frames: {tamanho_nominal: (imagem RGBA, (xhot, yhot))} -> bytes do arquivo Xcursor."""
    chunks = []
    for nominal, (im, (xh, yh)) in frames.items():
        raw = im.tobytes()  # RGBA -> ARGB pré-multiplicado
        data = b"".join(struct.pack("<I", (a << 24) | (r * a // 255) << 16 | (g * a // 255) << 8 | (b * a // 255))
                        for r, g, b, a in (raw[i:i + 4] for i in range(0, len(raw), 4)))
        chunks.append((nominal, struct.pack("<9I", 36, 0xfffd0002, nominal, 1, im.width, im.height, xh, yh, 0) + data))
    out = struct.pack("<4s3I", b"Xcur", 16, 0x10000, len(chunks))
    pos = 16 + 12 * len(chunks)
    for nominal, c in chunks:
        out += struct.pack("<3I", 0xfffd0002, nominal, pos); pos += len(c)
    return out + b"".join(c for _, c in chunks)

def frames(shape):
    body, lines, hot = shape
    return {n: render(body, lines, hot, s) for n, s in SCALES.items()}

if "--preview" in sys.argv:
    sheet = Image.new("RGBA", (260, 130), (60, 60, 60, 255))  # fundo cinza só para enxergar o contorno
    x = 10
    for shape in (arrow(), hand()):
        for n in (24, 32):
            im, _ = frames(shape)[n]
            sheet.alpha_composite(im, (x, 10)); x += im.width + 14
    sheet.resize((sheet.width * 3, sheet.height * 3), Image.NEAREST).save(sys.argv[sys.argv.index("--preview") + 1])
    sys.exit()

if OUT.exists():
    import shutil; shutil.rmtree(OUT)
cur = OUT / "cursors"; cur.mkdir(parents=True)
(cur / "left_ptr").write_bytes(xcursor(frames(arrow())))
(cur / "pointer").write_bytes(xcursor(frames(hand())))
for alias in ("default", "arrow", "top_left_arrow", "left_arrow"): (cur / alias).symlink_to("left_ptr")
for alias in ("hand1", "hand2", "pointing_hand", "9d800788f1b08800ae810202380a0822", "e29285e634086352946a0e7090d73106"):
    (cur / alias).symlink_to("pointer")
(OUT / "index.theme").write_text("[Icon Theme]\nName=System6-cursor\nComment=Seta sem perna e luva (gerado por gen-cursor.py)\nInherits=Adwaita\n")
print(f"gerado: {OUT}")
