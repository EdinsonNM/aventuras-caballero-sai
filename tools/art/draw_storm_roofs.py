#!/usr/bin/env python3
"""Dibuja los techos del nivel 7 (pixel art propio): edificios altos cuyo tejado
o azotea se pisa, chimeneas, pararrayos, veleta, torre final, la escalera que
une el nivel 6 con el 7 y la ciudad bajo la tormenta que va en el fondo.

    python3 tools/art/draw_storm_roofs.py

Crea assets/sprites/roofs/*.png y assets/sprites/town/stairs.png.
"""
import os
import random

from PIL import Image, ImageDraw

import draw_town as T
from draw_town import BLUE, CREAM, FIRE, GLASS, GREEN, INK, PURPLE, RED, ROSE, SKY, SOOT, STONE, WOOD, new, outline, window

OUT = os.path.join(T.SPR, "roofs")
SLATE = [(120, 134, 166, 255), (84, 96, 130, 255), (56, 62, 94, 255)]
METAL = [(214, 220, 232, 255), (150, 158, 180, 255), (96, 102, 128, 255)]
BRASS = [(255, 214, 110, 255), (222, 160, 62, 255), (150, 96, 46, 255)]
# Los edificios bajan hasta perderse en la niebla.
TALL = 440


def deepen(im, start):
    """Se oscurece hacia abajo: da altura."""
    px = im.load()
    for y in range(start, im.height):
        t = min(1.0, (y - start) / 230) * 0.72
        t = int(t * 6) / 6
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a:
                px[x, y] = tuple(round(c + (h - c) * t) for c, h in zip((r, g, b), (34, 34, 62))) + (a,)


def dark_window(d, x, y, w=12, h=13):
    d.rectangle((x, y, x + w - 1, y + h - 1), fill=WOOD[2])
    d.rectangle((x + 1, y + 1, x + w - 2, y + h - 2), fill=(48, 54, 88, 255))
    d.line((x + 2, y + h - 4, x + w - 5, y + 2), fill=(84, 96, 140, 255))
    d.line((x + w // 2, y + 1, x + w // 2, y + h - 2), fill=WOOD[2])
    d.line((x - 1, y + h, x + w, y + h), fill=WOOD[1])


def walls(im, d, w, top, wall, rng, lit):
    """Pared de l a r desde top hasta abajo, con vigas y ventanas."""
    l, r, h, fh = 6, w - 7, im.height, 36
    d.rectangle((l, top, r, h), fill=wall[1])
    d.rectangle((l, top, l + 2, h), fill=wall[0])
    d.rectangle((r - 7, top, r, h), fill=wall[2])
    d.rectangle((l, top, r, top + 3), fill=wall[2])
    n = max(1, (w - 16) // 27)
    step = (r - l) / n
    for f in range((h - top) // fh + 1):
        y0 = top + f * fh
        if f:
            d.rectangle((l, y0 - 1, r, y0 + 2), fill=WOOD[1])
            d.line((l, y0 - 1, r, y0 - 1), fill=WOOD[0])
        for i in range(n):
            cx = int(l + step * (i + 0.5))
            if i:
                x = int(l + step * i)
                d.rectangle((x, y0, x + 1, y0 + fh - 2), fill=WOOD[1])
            if rng.random() < lit:
                window(d, cx - 6, y0 + 12)
            else:
                dark_window(d, cx - 6, y0 + 12)
    for x in (l, r - 2):
        d.rectangle((x, top, x + 2, h), fill=WOOD[1])
        d.line((x, top, x, h), fill=WOOD[0])
    for _ in range(w // 10):  # desconchones
        x, y = rng.randint(l + 4, r - 10), rng.randint(top + 6, h - 8)
        if im.getpixel((x, y)) == wall[1] and im.getpixel((x + 4, y + 1)) == wall[1]:
            d.line((x, y, x + 4, y), fill=wall[2])
            d.line((x + 1, y + 1, x + 3, y + 1), fill=wall[2])


def tiled(name, w, pal, wall, seed, lit=0.4):
    """Edificio con tejado de tejas. La cumbre, donde se pisa, es la fila 1."""
    rng = random.Random(seed)
    im = new(w, TALL)
    d = ImageDraw.Draw(im)
    walls(im, d, w, 24, wall, rng, lit)
    for k in range(26):  # faldón: casi recto, para que se vea dónde se pisa
        ins = max(0, 5 - k * 6 // 26)
        c = pal[0] if k < 2 else pal[2] if k % 6 == 5 else pal[1]
        d.line((1 + ins, 1 + k, w - 2 - ins, 1 + k), fill=c)
        if k >= 2 and k % 6 != 5:
            for x in range(3 + ins + (k // 6 % 2) * 4, w - 3 - ins, 8):
                d.point((x, 1 + k), fill=pal[2])
            if k % 6 == 0:
                for _ in range(w // 16):
                    x = rng.randint(4 + ins, w - 10 - ins)
                    d.line((x, 1 + k, x + 3, 1 + k), fill=pal[0])
    for x in range(8, w - 8, 12):  # tejas de la cumbre
        d.rectangle((x, 1, x + 9, 3), fill=pal[0])
        d.line((x + 10, 1, x + 10, 3), fill=pal[2])
    d.rectangle((1, 25, w - 2, 27), fill=METAL[2])  # canalón
    d.line((1, 25, w - 2, 25), fill=METAL[1])
    outline(im)
    deepen(im, 90)
    im.save(os.path.join(OUT, name + ".png"))


def terrace(name, w, wall, seed, lit=0.3):
    """Azotea de piedra con cornisa."""
    rng = random.Random(seed)
    im = new(w, TALL)
    d = ImageDraw.Draw(im)
    walls(im, d, w, 18, wall, rng, lit)
    d.rectangle((3, 1, w - 4, 16), fill=STONE[1])
    d.rectangle((3, 1, w - 4, 3), fill=STONE[0])
    for y in (4, 10):
        for x in range(4 + (y == 10) * 7, w - 6, 14):
            d.rectangle((x, y + 1, min(w - 6, x + 12), y + 5), fill=rng.choice((STONE[1], STONE[1], STONE[2])))
            d.line((x, y, min(w - 6, x + 12), y), fill=STONE[2])
    d.rectangle((1, 15, w - 2, 18), fill=STONE[2])
    d.line((1, 15, w - 2, 15), fill=STONE[0])
    for x in range(8, w - 10, 12):  # ménsulas
        d.rectangle((x, 19, x + 4, 22), fill=STONE[2])
        d.rectangle((x, 21, x + 4, 22), fill=STONE[3])
    outline(im)
    deepen(im, 90)
    im.save(os.path.join(OUT, name + ".png"))


def props():
    im = new(20, 30)  # chimenea
    d = ImageDraw.Draw(im)
    d.rectangle((4, 5, 15, 28), fill=(168, 92, 78, 255))
    d.rectangle((11, 5, 15, 28), fill=(128, 66, 66, 255))
    for y in range(8, 28, 4):
        d.line((4, y, 15, y), fill=(104, 54, 58, 255))
        d.point((7 + y % 8, y + 2), fill=(104, 54, 58, 255))
    d.rectangle((2, 1, 17, 5), fill=STONE[1])
    d.line((2, 1, 17, 1), fill=STONE[0])
    outline(im).save(os.path.join(OUT, "chimney.png"))

    im = new(40, 26)  # respiradero de aire caliente
    d = ImageDraw.Draw(im)
    d.rectangle((4, 8, 35, 24), fill=METAL[1])
    d.rectangle((28, 8, 35, 24), fill=METAL[2])
    d.rectangle((1, 3, 38, 8), fill=METAL[1])
    d.line((1, 3, 38, 3), fill=METAL[0])
    d.rectangle((5, 1, 34, 3), fill=FIRE[2])
    d.rectangle((9, 1, 30, 2), fill=FIRE[1])
    for y in (12, 16, 20):
        d.rectangle((9, y, 30, y + 1), fill=INK)
        d.line((9, y + 2, 30, y + 2), fill=FIRE[3])
    outline(im).save(os.path.join(OUT, "vent.png"))

    im = new(18, 62)  # pararrayos
    d = ImageDraw.Draw(im)
    d.rectangle((8, 8, 9, 58), fill=METAL[1])
    d.line((8, 8, 8, 58), fill=METAL[0])
    d.rectangle((3, 56, 14, 60), fill=STONE[2])
    d.line((3, 56, 14, 56), fill=STONE[0])
    d.ellipse((5, 14, 12, 21), fill=BRASS[1])
    d.rectangle((7, 15, 8, 16), fill=BRASS[0])
    d.polygon(((8, 1), (9, 1), (11, 9), (6, 9)), fill=METAL[0])
    outline(im).save(os.path.join(OUT, "rod.png"))

    im = new(34, 44)  # veleta de gallo
    d = ImageDraw.Draw(im)
    d.rectangle((16, 16, 17, 42), fill=METAL[2])
    d.line((5, 22, 28, 22), fill=METAL[1])
    d.polygon(((28, 19), (32, 22), (28, 25)), fill=BRASS[1])
    d.polygon(((3, 19), (8, 22), (3, 25)), fill=BRASS[2])
    d.polygon(((8, 6), (13, 12), (20, 12), (23, 5), (26, 8), (23, 16), (18, 19), (12, 18), (7, 12)), fill=BRASS[1])
    d.line((13, 12, 20, 12), fill=BRASS[0])
    d.rectangle((23, 3, 25, 5), fill=RED[1])
    d.point((24, 7), fill=INK)
    outline(im).save(os.path.join(OUT, "vane.png"))

    im = new(60, 48)  # depósito de agua: se pisa a 46 px
    d = ImageDraw.Draw(im)
    for x in (9, 47):
        d.rectangle((x, 30, x + 3, 46), fill=WOOD[2])
    d.line((12, 45, 47, 32), fill=WOOD[2], width=2)
    d.rectangle((5, 3, 54, 31), fill=WOOD[1])
    d.rectangle((44, 3, 54, 31), fill=WOOD[2])
    for x in range(12, 54, 7):
        d.line((x, 4, x, 31), fill=WOOD[2])
    for y in (9, 25):
        d.rectangle((4, y, 55, y + 2), fill=METAL[2])
        d.line((4, y, 55, y), fill=METAL[1])
    d.rectangle((2, 1, 57, 4), fill=WOOD[0])
    outline(im).save(os.path.join(OUT, "tank.png"))

    im = new(64, 156)  # torre de agua: bajo las patas se pasa caminando
    d = ImageDraw.Draw(im)
    for x in (8, 52):
        d.rectangle((x, 108, x + 3, 154), fill=METAL[2])
        d.line((x, 108, x, 154), fill=METAL[1])
    for a, b in ((10, 53), (53, 10)):
        d.line((a, 112, b, 150), fill=METAL[2])
    d.rectangle((5, 7, 58, 109), fill=WOOD[1])
    d.rectangle((47, 7, 58, 109), fill=WOOD[2])
    d.line((5, 7, 5, 109), fill=WOOD[0])
    for x in range(12, 58, 7):
        d.line((x, 8, x, 109), fill=WOOD[2])
    for y in (18, 44, 70, 98):
        d.rectangle((4, y, 59, y + 2), fill=METAL[2])
        d.line((4, y, 59, y), fill=METAL[1])
    d.rectangle((2, 1, 61, 6), fill=METAL[1])
    d.line((2, 1, 61, 1), fill=METAL[0])
    outline(im).save(os.path.join(OUT, "water_tower.png"))

    im = new(88, 104)  # pérgola de la arena: se pisa a 100 px
    d = ImageDraw.Draw(im)
    for x in (10, 73):
        d.rectangle((x, 8, x + 4, 102), fill=WOOD[1])
        d.line((x, 8, x, 102), fill=WOOD[0])
        d.line((x + 4, 8, x + 4, 102), fill=WOOD[2])
    for k in range(16):
        d.rectangle((14 + k, 24 - k, 16 + k, 25 - k), fill=WOOD[2])
        d.rectangle((71 - k, 24 - k, 73 - k, 25 - k), fill=WOOD[2])
    d.rectangle((1, 3, 86, 9), fill=WOOD[1])
    d.rectangle((1, 3, 86, 4), fill=WOOD[0])
    for x in range(9, 86, 11):
        d.line((x, 3, x, 9), fill=WOOD[2])
    outline(im).save(os.path.join(OUT, "pergola.png"))

    im = new(46, 58)  # globo del que cuelga una cuerda (pelea en el aire)
    d = ImageDraw.Draw(im)
    d.ellipse((2, 1, 43, 42), fill=RED[1])
    d.polygon([(6, 32), (39, 32), (27, 47), (18, 47)], fill=RED[1])
    for x0, x1, k in ((10, 35, CREAM), (17, 28, RED)):
        d.ellipse((x0, 1, x1, 42), fill=k[1])
        d.polygon([(x0 + 1, 32), (x1 - 1, 32), (25 if x1 > 30 else 24, 47), (20 if x1 > 30 else 21, 47)], fill=k[1])
    d.arc((2, 1, 43, 42), 180, 280, fill=CREAM[0])
    d.arc((3, 2, 42, 41), 0, 80, fill=RED[2])
    d.rectangle((4, 23, 41, 25), fill=BRASS[1])
    d.line((4, 23, 41, 23), fill=BRASS[0])
    d.line((18, 47, 18, 52), fill=WOOD[2])
    d.line((27, 47, 27, 52), fill=WOOD[2])
    d.rectangle((15, 51, 30, 56), fill=WOOD[1])
    d.rectangle((15, 51, 30, 52), fill=WOOD[0])
    outline(im).save(os.path.join(OUT, "balloon.png"))

    im = new(48, 14)  # tablones sueltos entre dos techos
    d = ImageDraw.Draw(im)
    for k in range(3):
        d.rectangle((1 + k * 16, 1, 14 + k * 16, 8), fill=WOOD[1])
        d.rectangle((1 + k * 16, 1, 14 + k * 16, 2), fill=WOOD[0])
        d.line((4 + k * 16, 5, 11 + k * 16, 5), fill=WOOD[2])
    d.rectangle((3, 9, 44, 11), fill=WOOD[2])
    outline(im).save(os.path.join(OUT, "planks.png"))

    im = new(10, 14)  # polea de la tirolina
    d = ImageDraw.Draw(im)
    d.ellipse((2, 1, 7, 6), fill=METAL[1])
    d.point((4, 3), fill=INK)
    d.line((4, 6, 4, 10), fill=METAL[2])
    d.rectangle((1, 10, 8, 12), fill=RED[1])
    outline(im).save(os.path.join(OUT, "pulley.png"))

    im = new(12, 34)  # poste de la tirolina
    d = ImageDraw.Draw(im)
    d.rectangle((4, 2, 7, 32), fill=WOOD[1])
    d.line((4, 2, 4, 32), fill=WOOD[0])
    d.rectangle((2, 1, 9, 4), fill=METAL[1])
    d.rectangle((2, 29, 9, 32), fill=STONE[2])
    outline(im).save(os.path.join(OUT, "post.png"))

    im = new(48, 74)  # puerta de la torre
    d = ImageDraw.Draw(im)
    d.pieslice((3, 1, 44, 42), 180, 360, fill=STONE[2])
    d.rectangle((3, 21, 44, 72), fill=STONE[2])
    d.pieslice((9, 7, 38, 36), 180, 360, fill=INK)
    d.rectangle((9, 21, 38, 72), fill=INK)
    d.pieslice((12, 10, 35, 33), 180, 360, fill=GLASS[1])
    d.rectangle((12, 21, 35, 72), fill=GLASS[1])
    d.rectangle((16, 26, 31, 72), fill=GLASS[0])
    for x, y in ((4, 28), (39, 28), (4, 44), (39, 44), (4, 60), (39, 60)):
        d.rectangle((x, y, x + 4, y + 7), fill=STONE[1])
    outline(im).save(os.path.join(OUT, "door.png"))


STEP_W, STEP_H, STEPS = 9, 6, 15


def stairs():
    """Escalera de piedra: 15 peldaños de 9x6 (135 px de ancho y 90 de alto)."""
    w, h, rail = STEP_W * STEPS, STEP_H * STEPS, 20
    im = new(w + 2, h + rail)
    d = ImageDraw.Draw(im)
    rng = random.Random(4)
    for i in range(STEPS):
        x, y = 1 + i * STEP_W, rail + h - (i + 1) * STEP_H
        d.rectangle((x, y, x + STEP_W - 1, rail + h - 1), fill=STONE[2])
    for y in range(rail + 8, rail + h, 8):
        for x in range((y // 8 % 2) * 7 - 7, w, 14):
            c = rng.choice((STONE[2], STONE[2], STONE[3], STONE[1]))
            for yy in range(y, min(rail + h, y + 7)):
                for xx in range(max(0, x), min(w, x + 13)):
                    if im.getpixel((xx, yy))[3]:
                        im.putpixel((xx, yy), c)
    for i in range(STEPS):
        x, y = 1 + i * STEP_W, rail + h - (i + 1) * STEP_H
        d.rectangle((x, y, x + STEP_W - 1, y + 2), fill=STONE[0])
        d.line((x, y + 3, x + STEP_W - 1, y + 3), fill=STONE[3])
        d.line((x, y, x, y + STEP_H - 1), fill=(210, 210, 222, 255))
        if i % 3 == 1:
            d.rectangle((x + 3, y - 15, x + 4, y - 1), fill=WOOD[1])
    a = (1 + STEP_W, rail + h - 2 * STEP_H - 15)
    b = (w - STEP_W, rail + h - (STEPS - 1) * STEP_H - 15)
    d.line(a + b, fill=WOOD[2], width=4)
    d.line((a[0], a[1] - 1, b[0], b[1] - 1), fill=WOOD[0], width=2)
    outline(im).save(os.path.join(T.OUT, "stairs.png"))


def backgrounds():
    town, T.OUT = T.OUT, OUT
    haze = (62, 70, 112)
    T.background("bg_far", 130, 31, (9, 16, 14, 40), (84, 92, 136), 0.72, None, 0.12)
    T.background("bg_mid", 150, 44, (18, 30, 40, 84), haze, 0.62, T.mid_extra, 0.2)
    T.background("bg_near", 230, 57, (30, 48, 90, 140), (44, 48, 84), 0.6, None, 0.22)
    T.OUT = town


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    tiled("roof_64", 76, RED, SKY, 1)
    tiled("roof_96", 108, SLATE, CREAM, 2)
    tiled("roof_128", 140, BLUE, ROSE, 3)
    tiled("roof_176", 188, PURPLE, SKY, 4)
    tiled("roof_224", 236, GREEN, CREAM, 5)
    terrace("terrace_96", 108, ROSE, 6)
    terrace("terrace_160", 172, SKY, 7)
    terrace("terrace_400", 412, CREAM, 8)
    terrace("tower_64", 76, SKY, 9, 0.5)
    props()
    stairs()
    backgrounds()
