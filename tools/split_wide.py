#!/usr/bin/env python3
"""Separa cuadros pegados en una hoja de ChatGPT (fondo magenta): busca, cerca
de cada corte pedido (fracción del ancho), la columna con menos píxeles de
dibujo y la vacía para que import_sheet.gd vea los cuadros por separado.
    python3 tools/split_wide.py hoja.png salida.png 0.25 0.5 0.75
"""
import sys
from PIL import Image

src, dst, cuts = sys.argv[1], sys.argv[2], [float(c) for c in sys.argv[3:]]
im = Image.open(src).convert("RGB")
w, h = im.size
px = im.load()


def ink(x):
    n = 0
    for y in range(h):
        r, g, b = px[x, y]
        if not (r > 200 and g < 80 and b > 200):
            n += 1
    return n


for c in cuts:
    x0 = int(c * w)
    best = min(range(x0 - w // 20, x0 + w // 20), key=ink)
    for x in range(best - 2, best + 3):
        for y in range(h):
            px[x, y] = (255, 0, 255)
    print("corte en", best, "tinta", ink(best))
im.save(dst)
