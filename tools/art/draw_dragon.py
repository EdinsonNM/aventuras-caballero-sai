#!/usr/bin/env python3
"""Dibuja por piezas el Dragón Mecánico, jefe del nivel 7 (pixel art propio).

    python3 tools/art/draw_dragon.py

Crea assets/sprites/boss/dragon/, mirando a la derecha:
  head.png    72x52, 4 cuadros: boca cerrada, abierta, cargando fuego, mareado.
              El cuello entra en (14, 30) y la boca queda en (62, 32)
  body.png    100x70, 2 filas: entero, dañado. El cuello sale de (88, 20), la
              cola de (6, 34) y el ala de (52, 14)
  wing.png    128x196, 5 cuadros de aleteo; el hombro está en (20, 106)
  neck.png    20x20: anilla del cuello y de la cola
  tail.png    26x20: punta de la cola
  leg.png     34x40, 2 cuadros: apoyada, recogida. La cadera está en (14, 6)
  fire.png    20x20, 4 cuadros de la bola de fuego
"""
import math
import os

from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "sprites", "boss", "dragon")
INK = (24, 16, 30, 255)
STEEL = [(186, 200, 224, 255), (122, 138, 172, 255), (80, 92, 130, 255), (50, 56, 88, 255)]
RED = [(255, 120, 84, 255), (214, 58, 52, 255), (146, 34, 50, 255), (92, 24, 44, 255)]
GOLD = [(255, 226, 128, 255), (232, 168, 60, 255), (156, 98, 44, 255)]
FIRE = [(255, 250, 200, 255), (255, 204, 84, 255), (255, 134, 42, 255), (214, 62, 36, 255)]


def new(w, h):
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def outline(im):
    src, px = im.copy().load(), im.load()
    for y in range(im.height):
        for x in range(im.width):
            if src[x, y][3] == 0 and any(
                    0 <= x + a < im.width and 0 <= y + b < im.height and src[x + a, y + b][3] > 200
                    for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                px[x, y] = INK
    return im


def sheet(frames, name, cols=None):
    cols = cols or len(frames)
    w, h = frames[0].size
    out = new(w * cols, h * math.ceil(len(frames) / cols))
    for i, f in enumerate(frames):
        out.paste(f, (i % cols * w, i // cols * h))
    out.save(os.path.join(OUT, name + ".png"))


def head(kind):
    im = new(72, 52)
    d = ImageDraw.Draw(im)
    drop = {"shut": 0, "open": 9, "fire": 10, "dizzy": 4}[kind]
    # Mandíbula, que gira desde atrás.
    j = [(24, 34), (38, 36 + drop // 2), (62, 35 + drop), (64, 38 + drop), (40, 42 + drop), (24, 41)]
    if drop:
        glow = FIRE[1] if kind == "fire" else RED[3]
        d.polygon([(28, 32), (62, 32), (60, 34 + drop), (36, 38 + drop // 2)], fill=glow)
        if kind == "fire":
            d.polygon([(38, 32), (62, 32), (60, 33 + drop), (44, 35 + drop // 2)], fill=FIRE[0])
    d.polygon(j, fill=STEEL[2])
    d.line([(24, 41), (40, 42 + drop), (62, 38 + drop)], fill=STEEL[3])
    for k in range(4):
        x = 42 + k * 5
        y = 36 + drop // 2 + (k + 1) * (drop - drop // 2) // 5
        d.polygon([(x, y), (x + 3, y), (x + 1, y - 4)], fill=(248, 244, 232, 255))
    # Cuernos hacia atrás.
    for (a, b, c), col in ((((26, 13), (4, 2), (22, 20)), GOLD[2]), (((32, 12), (8, 0), (27, 18)), GOLD[1])):
        d.polygon([a, b, c], fill=col)
    d.line([(31, 12), (9, 1)], fill=GOLD[0])
    # Cráneo y morro.
    d.polygon([(12, 22), (24, 12), (38, 12), (47, 20), (62, 22), (67, 27), (66, 33), (36, 34), (24, 39), (13, 37)], fill=STEEL[1])
    d.polygon([(12, 30), (36, 29), (66, 30), (66, 33), (36, 34), (24, 39), (13, 37)], fill=STEEL[2])
    d.line([(24, 13), (38, 13), (47, 21), (62, 23)], fill=STEEL[0], width=1)
    d.polygon([(37, 13), (47, 20), (62, 22), (60, 24), (45, 23), (35, 17)], fill=RED[1])
    d.line([(38, 13), (47, 20), (61, 22)], fill=RED[0])
    d.rectangle((60, 25, 63, 26), fill=INK)  # nariz
    d.polygon([(12, 24), (3, 20), (12, 31)], fill=RED[2])  # aletas de la nuca
    d.polygon([(12, 30), (4, 32), (14, 37)], fill=RED[2])
    for k in range(4):
        x = 42 + k * 6
        d.polygon([(x, 33), (x + 3, 33), (x + 1, 37)], fill=(248, 244, 232, 255))
    for x, y in ((17, 26), (20, 34), (29, 31), (52, 27)):
        d.rectangle((x, y, x + 1, y + 1), fill=STEEL[3])
    # Ojo.
    d.polygon([(30, 19), (43, 22), (41, 27), (31, 26)], fill=INK)
    if kind == "dizzy":
        d.line([(33, 21), (38, 25)], fill=STEEL[0])
        d.line([(38, 21), (33, 25)], fill=STEEL[0])
    else:
        d.polygon([(32, 21), (41, 23), (39, 26), (33, 25)], fill=FIRE[2])
        d.rectangle((35, 23, 37, 25), fill=FIRE[0])
    d.line([(29, 17), (43, 21)], fill=STEEL[3], width=2)
    return outline(im)


def body(hurt):
    im = new(100, 70)
    d = ImageDraw.Draw(im)
    d.polygon([(4, 28), (22, 14), (52, 7), (80, 9), (95, 17), (96, 30), (86, 48), (62, 60), (34, 58), (14, 44)], fill=STEEL[1])
    d.polygon([(8, 38), (34, 46), (64, 46), (92, 34), (86, 48), (62, 60), (34, 58), (14, 44)], fill=GOLD[2])
    for k in range(7):  # placas del vientre
        x = 22 + k * 9
        d.line([(x, 42), (x + 2, 52 if k in (0, 6) else 56)], fill=(110, 66, 40, 255), width=1)
        d.line([(x + 2, 44), (x + 4, 50 if k in (0, 6) else 55)], fill=GOLD[1])
    d.polygon([(4, 28), (22, 14), (52, 7), (80, 9), (95, 17), (80, 14), (52, 12), (24, 19)], fill=STEEL[0])
    for a, b in (((30, 13), (34, 45)), ((58, 8), (60, 46)), ((80, 10), (82, 39))):
        d.line([a, b], fill=STEEL[3], width=2)
        d.line([(a[0] + 2, a[1] + 1), (b[0] + 2, b[1] - 1)], fill=STEEL[0])
    for k in range(5):  # púas del lomo
        x = 16 + k * 14
        y = [16, 12, 9, 8, 9][k]
        d.polygon([(x - 4, y + 4), (x + 1, y - 8), (x + 6, y + 3)], fill=RED[1])
        d.line([(x + 1, y - 7), (x - 3, y + 3)], fill=RED[0])
    # Núcleo de fuego.
    d.ellipse((62, 18, 80, 36), fill=INK)
    d.ellipse((64, 20, 78, 34), fill=FIRE[3])
    d.ellipse((66, 22, 76, 32), fill=FIRE[2])
    d.ellipse((68, 24, 73, 29), fill=FIRE[0])
    d.line([(71, 18), (71, 36)], fill=STEEL[3])
    for x, y in ((14, 32), (24, 28), (42, 20), (42, 38), (52, 26), (90, 24)):
        d.rectangle((x, y, x + 1, y + 1), fill=STEEL[3])
    if hurt:
        for pts in ([(38, 14), (44, 22), (40, 28), (48, 38)], [(84, 14), (88, 22), (84, 30)], [(18, 24), (24, 34), (20, 40)]):
            d.line(pts, fill=INK, width=2)
        d.polygon([(44, 20), (56, 22), (54, 34), (46, 32)], fill=INK)
        d.line([(46, 24), (54, 31)], fill=FIRE[2])
        d.line([(47, 30), (53, 24)], fill=GOLD[1])
    return outline(im)


def wing(a):
    """Ala con cuatro varillas; a es el ángulo del brazo (negativo = arriba)."""
    im = new(128, 196)
    d = ImageDraw.Draw(im)
    s = (20, 106)
    elbow = (s[0] - 2 + 30 * math.cos(a - 0.5), s[1] + 30 * math.sin(a - 0.5))
    tips = []
    for k, (da, r) in enumerate(((0.0, 72), (0.42, 66), (0.86, 56), (1.35, 42))):
        side = 1 if a < 0.35 else -1
        ang = a + da * side * (0.9 if side > 0 else 0.7)
        tips.append((elbow[0] + r * math.cos(ang), elbow[1] + r * math.sin(ang)))
    # Tela entre varilla y varilla, con el borde comido.
    ends = tips + [(s[0] - 12, s[1] + (16 if a < 0.35 else -10))]
    for k in range(4):
        p, q = ends[k], ends[k + 1]
        m = ((p[0] + q[0]) / 2 * 0.78 + elbow[0] * 0.22, (p[1] + q[1]) / 2 * 0.78 + elbow[1] * 0.22)
        d.polygon([elbow, p, m], fill=RED[1])
        d.polygon([elbow, m, q], fill=RED[2])
    d.polygon([s, elbow, ends[-1]], fill=RED[2])
    for p in tips:
        d.line([elbow, p], fill=STEEL[2], width=3)
        d.line([elbow, p], fill=STEEL[0], width=1)
        d.ellipse((p[0] - 2, p[1] - 2, p[0] + 2, p[1] + 2), fill=GOLD[1])
    d.line([s, elbow], fill=STEEL[2], width=7)
    d.line([(s[0], s[1] - 1), (elbow[0], elbow[1] - 1)], fill=STEEL[0], width=2)
    for p, r in ((s, 6), (elbow, 5)):
        d.ellipse((p[0] - r, p[1] - r, p[0] + r, p[1] + r), fill=GOLD[1])
        d.ellipse((p[0] - r + 2, p[1] - r + 2, p[0] + r - 2, p[1] + r - 2), fill=GOLD[2])
    return outline(im)


def neck():
    im = new(20, 20)
    d = ImageDraw.Draw(im)
    d.polygon([(6, 4), (10, 0), (14, 4)], fill=RED[1])
    d.ellipse((2, 3, 17, 18), fill=STEEL[2])
    d.ellipse((3, 3, 15, 14), fill=STEEL[1])
    d.arc((3, 3, 16, 16), 190, 300, fill=STEEL[0])
    d.rectangle((8, 9, 11, 12), fill=GOLD[1])
    return outline(im)


def tail():
    im = new(26, 20)
    d = ImageDraw.Draw(im)
    d.polygon([(24, 6), (24, 13), (12, 13), (12, 6)], fill=STEEL[2])
    d.polygon([(16, 9), (12, 1), (1, 9), (12, 18)], fill=GOLD[1])
    d.polygon([(16, 9), (12, 1), (1, 9)], fill=GOLD[0])
    return outline(im)


def leg(folded):
    im = new(34, 40)
    d = ImageDraw.Draw(im)
    if folded:
        d.line([(14, 8), (22, 16)], fill=STEEL[2], width=10)
        d.line([(22, 17), (10, 23)], fill=STEEL[1], width=6)
        foot = (4, 22)
    else:
        d.line([(14, 8), (20, 20)], fill=STEEL[2], width=11)
        d.line([(20, 20), (13, 33)], fill=STEEL[1], width=6)
        foot = (10, 32)
    d.ellipse((7, 1, 21, 15), fill=STEEL[1])
    d.ellipse((11, 5, 17, 11), fill=GOLD[1])
    x, y = foot
    d.rectangle((x - 2, y, x + 12, y + 4), fill=STEEL[2])
    for k in range(3):
        d.polygon([(x + 2 + k * 6, y), (x + 8 + k * 6, y + 3), (x + 2 + k * 6, y + 6)], fill=GOLD[0])
    return outline(im)


def ball(f):
    im = new(20, 20)
    d = ImageDraw.Draw(im)
    for k, (r, c) in enumerate(((8, FIRE[3]), (6, FIRE[2]), (4, FIRE[1]), (2, FIRE[0]))):
        pts = []
        for i in range(16):
            q = 2 * math.pi * i / 16
            rr = r + (1.6 if (i + f * 2 + k) % 4 < 2 else -0.6) * (1 if k < 3 else 0)
            pts.append((9.5 + rr * math.cos(q), 9.5 + rr * math.sin(q)))
        d.polygon(pts, fill=c)
    return im


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    sheet([head(k) for k in ("shut", "open", "fire", "dizzy")], "head")
    sheet([body(False), body(True)], "body", 1)
    sheet([wing(a) for a in (-1.35, -0.8, -0.2, 0.4, 0.95)], "wing")
    neck().save(os.path.join(OUT, "neck.png"))
    tail().save(os.path.join(OUT, "tail.png"))
    sheet([leg(False), leg(True)], "leg")
    sheet([ball(f) for f in range(4)], "fire")
