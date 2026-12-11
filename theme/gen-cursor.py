#!/usr/bin/env python3
"""Gera o tema de cursor "System6-cursor" em ~/.local/share/icons/System6-cursor (formato Xcursor)
a partir dos cursores originais do Mac clássico (recursos 'CURS' 16x16) do projeto
https://github.com/zenwheel/classic-mac-cursors, lidos de um clone local (não são copiados para este repo:
são arte da Apple sem licença declarada). Diferenças em relação ao projeto original:
  - a seta padrão perde a "perninha";
  - corpo branco com contorno preto (invertido, combina com o rice);
  - hotspot lido na ordem certa do recurso (vertical, depois horizontal);
  - "carregando" usa o relógio de pulso do Mac.
Chamado pelo render.sh (exporta BG/FG). Fonte do clone: $CLASSIC_MAC_CURSORS ou ~/.local/src/classic-mac-cursors.
Prévia: gen-cursor.py --preview ARQUIVO.png"""
import os, re, struct, sys, glob, shutil, pathlib

BG, FG = os.environ["BG"], os.environ["FG"]
HOME = pathlib.Path.home()
SRC = pathlib.Path(os.environ.get("CLASSIC_MAC_CURSORS", HOME / ".local/src/classic-mac-cursors"))
OUT = pathlib.Path(os.environ.get("XDG_DATA_HOME", HOME / ".local/share")) / "icons/System6-cursor"
SCALES = {16: 1, 32: 2, 48: 3, 64: 4}  # tamanho nominal -> ampliação inteira (pixel art nítida)
FRAME_MS = 120                          # relógio de pulso: ponteiro a cada 120 ms
if not SRC.exists():
    sys.exit(f"gen-cursor: {SRC} não existe (git clone https://github.com/zenwheel/classic-mac-cursors {SRC}); cursor não gerado")

def rgb(h): return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))
C_BODY, C_EDGE = rgb(FG) + (255,), rgb(BG) + (255,)

def load():
    """{nome: (corpo, contorno, (x, y))}, com corpo/contorno como conjuntos de pixels 16x16."""
    cursors = {}
    for f in sorted(glob.glob(str(SRC / "src/*.rez"))):
        c = pathlib.Path(f).read_bytes().decode("latin-1").replace("\r\n", "\n").replace("\r", "\n")
        c = re.sub(r"\s*/\*.*\*/", "", c)  # comentários
        for m in re.finditer(r"data\s+'CURS'\s+\((-?\d+),\s+\"([^\"]*)\"[^)]*\)\s+{([^}]*)};", c):
            hx = re.sub(r"[\s$\"]", "", m.group(3))
            if len(hx) != 136: continue
            bits = "".join(f"{int(ch, 16):04b}" for ch in hx[:64])
            mask = "".join(f"{int(ch, 16):04b}" for ch in hx[64:128])
            vy, hx_ = int(hx[128:132], 16), int(hx[132:136], 16)  # Point do Mac: vertical, horizontal
            body = {(i % 16, i // 16) for i, b in enumerate(bits) if b == "1"}
            edge = {(i % 16, i // 16) for i, b in enumerate(mask) if b == "1"} - body
            cursors[m.group(2)] = (body, edge, (hx_, vy))
    return cursors

def no_tail(body):
    """Seta padrão sem a perna: só a cabeça (linhas 0-9) e contorno refeito em volta dela."""
    body = {(x, y) for x, y in body if y <= 9}
    edge = {(x + dx, y + dy) for x, y in body for dx in (-1, 0, 1) for dy in (-1, 0, 1)} - body
    return body, edge

def pixels(shape, scale):
    """-> (largura, altura, [ARGB pré-multiplicado...], (xhot, yhot)) de um desenho 16x16."""
    body, edge, (hx, hy) = shape
    # regra: preenchimento branco com contorno preto. Se o desenho original já tem miolo branco
    # (luva, relógio), mantém as cores; se é preto sólido ou linha fina (seta, texto, cruz), inverte.
    area = body | edge
    solid_white = sum(all(n in area for n in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1))) for x, y in edge)
    keep = solid_white * 2 > len(body)
    cb, ce = (C_EDGE, C_BODY) if keep else (C_BODY, C_EDGE)  # cor dos pixels "body" e "edge"
    w = h = 16 * scale
    px = [0] * (w * h)
    for pts, col in ((edge, ce), (body, cb)):
        argb = (col[3] << 24) | (col[0] << 16) | (col[1] << 8) | col[2]
        for x, y in pts:
            if 0 <= x < 16 and 0 <= y < 16:
                for dy in range(scale):
                    for dx in range(scale):
                        px[(y * scale + dy) * w + x * scale + dx] = argb
    return w, h, px, (hx * scale, hy * scale)

def xcursor(chunks):
    """chunks: [(nominal, w, h, pixels, (xhot, yhot), delay_ms)] -> bytes de um arquivo Xcursor."""
    body = []
    for nominal, w, h, px, (xh, yh), delay in chunks:
        body.append(struct.pack("<9I", 36, 0xfffd0002, nominal, 1, w, h, xh, yh, delay) + struct.pack(f"<{len(px)}I", *px))
    out = struct.pack("<4s3I", b"Xcur", 16, 0x10000, len(chunks))
    pos = 16 + 12 * len(chunks)
    for (nominal, *_), c in zip(chunks, body):
        out += struct.pack("<3I", 0xfffd0002, nominal, pos); pos += len(c)
    return out + b"".join(body)

def build_files(cur):
    """{arquivo: bytes}; cursores animados (nome-NN) viram um arquivo com vários quadros."""
    files = {}
    groups = {}
    for name in cur:
        groups.setdefault(re.sub(r"-\d{2}$", "", name), []).append(name)
    for base, names in groups.items():
        if base == "progress": continue  # "carregando" usa o relógio de pulso (wait)
        names.sort()
        chunks = []
        for nominal, scale in SCALES.items():
            for n in names:
                shape = cur[n]
                if base == "default":
                    shape = (*no_tail(shape[0]), shape[2])
                w, h, px, hot = pixels(shape, scale)
                chunks.append((nominal, w, h, px, hot, FRAME_MS if len(names) > 1 else 0))
        files[base] = xcursor(chunks)
    return files

if "--preview" in sys.argv:
    from PIL import Image
    cur = load()
    show = ["default", "pointer", "text", "wait-01", "wait-04", "crosshair", "size_hor", "size_fdiag", "all-scroll", "help", "openhand", "no-drop"]
    sheet = Image.new("RGBA", (len(show) * 40 + 10, 90), (60, 60, 60, 255))
    for i, name in enumerate(show):
        shape = cur[name] if name != "default" else (*no_tail(cur["default"][0]), cur["default"][2])
        w, h, px, _ = pixels(shape, 2)
        im = Image.new("RGBA", (w, h))
        im.putdata([((p >> 16) & 255, (p >> 8) & 255, p & 255, p >> 24) for p in px])
        sheet.alpha_composite(im, (10 + i * 40, 10))
    sheet.resize((sheet.width * 3, sheet.height * 3), Image.NEAREST).save(sys.argv[sys.argv.index("--preview") + 1])
    sys.exit()

cur = load()
if "default" not in cur or "pointer" not in cur:
    sys.exit(f"gen-cursor: não achei os recursos CURS em {SRC}/src; cursor não gerado")
if OUT.exists():
    shutil.rmtree(OUT)
(OUT / "cursors").mkdir(parents=True)
for name, data in build_files(cur).items():
    (OUT / "cursors" / name).write_bytes(data)
# apelidos do projeto original (aliases), na ordem, sem sobrescrever; "progress" aponta para o relógio
links = [("progress", "wait"), ("grab", "openhand"), ("grabbing", "dnd-move"), ("left_ptr", "default"),
         ("arrow", "default"), ("top_left_arrow", "default"), ("text", "text")]
for line in (SRC / "aliases").read_text().splitlines():
    if len(line.split()) == 2: links.append(tuple(line.split()))
for src, dst in links:
    p = OUT / "cursors" / src
    if src != dst and not p.exists() and not p.is_symlink():
        p.symlink_to(dst)
(OUT / "index.theme").write_text("[Icon Theme]\nName=System6-cursor\nComment=Cursores do Mac classico (gerado por gen-cursor.py)\nInherits=Adwaita\n")
print(f"gerado: {OUT} ({len(list((OUT / 'cursors').iterdir()))} cursores)")
