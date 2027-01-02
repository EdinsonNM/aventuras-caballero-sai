#!/usr/bin/env python3
"""Dibuja la bajada en globo y los techos de la fábrica (pixel art propio): los
enemigos del aire, las grúas con su pilar, las naves de
ladrillo cuyo techo se pisa, la caldera, la chimenea grande y la fábrica que
va en el fondo.

    python3 tools/art/draw_factory.py

Crea assets/sprites/factory/*.png.
"""
import math
import os
import random

from PIL import Image, ImageDraw

import draw_town as T
from draw_storm_roofs import BRASS, METAL, TALL, deepen
from draw_town import BG_W, CREAM, FIRE, FRAMES, INK, PURPLE, RED, SMOKE, STONE, WOOD, mix, new, outline, smoke, stack

OUT = os.path.join(T.SPR, "factory")
BRICK = [(176, 96, 84, 255), (142, 70, 68, 255), (102, 48, 56, 255)]
SOOTY = [(128, 92, 104, 255), (98, 68, 84, 255), (68, 46, 64, 255)]
IRON = [(150, 158, 180, 255), (98, 104, 130, 255), (62, 66, 92, 255), (42, 42, 64, 255)]
YELLOW = (250, 200, 62, 255)
HOT = [(255, 226, 120, 255), (255, 158, 50, 255), (214, 84, 36, 255)]


def save(im, name):
    im.save(os.path.join(OUT, name + ".png"))


def envelope(d, x0, y0, w, h, pal, alt, neck):
    """Tela del globo a gajos: w x h px, que se estrecha hasta `neck`."""
    def half(k):
        t = k / (h - 1)
        if t < 0.55:
            return w / 2 * math.sqrt(max(0.0, 1 - ((0.55 - t) / 0.55) ** 2))
        return w / 2 + (neck / 2 - w / 2) * ((t - 0.55) / 0.45) ** 1.7
    for k in range(h):
        r = half(k)
        cx = x0 + w / 2
        for x in range(round(cx - r), round(cx + r)):
            u = (x + 0.5 - cx) / max(r, 1)
            gore = int((math.asin(max(-1, min(1, u))) / math.pi + 0.5) * 7)
            c = pal if gore % 2 == 0 else alt
            shade = 0 if u < -0.35 and k < h * 0.5 else 2 if u > 0.62 else 1
            d.point((x, y0 + k), fill=c[shade])
    for k, c in ((int(h * 0.5), BRASS[0]), (int(h * 0.5) + 1, BRASS[1]), (int(h * 0.5) + 2, BRASS[1]), (int(h * 0.5) + 3, BRASS[2])):
        r = half(k)
        d.line((round(x0 + w / 2 - r), y0 + k, round(x0 + w / 2 + r) - 1, y0 + k), fill=c)


def clouds():
    """Nubes que pasan hacia arriba mientras baja el globo; se tiñen al usarlas."""
    im = new(56, 26)
    d = ImageDraw.Draw(im)
    for c, dy in (((214, 206, 222, 255), 0), ((255, 255, 255, 255), -3)):
        for x, y, r in ((12, 17, 7), (24, 13, 10), (37, 14, 9), (46, 18, 6)):
            d.ellipse((x - r, y - r + dy + 2, x + r, y + r + dy - 1), fill=c)
    save(im, "cloud")


def sky_enemies():
    im = new(40, 44)  # globo oscuro del que cuelgan robots y minas
    d = ImageDraw.Draw(im)
    envelope(d, 2, 1, 36, 36, PURPLE, [IRON[1], IRON[2], IRON[3]], 8)
    d.line((18, 37, 18, 43), fill=IRON[2])
    d.line((21, 37, 21, 43), fill=IRON[2])
    save(outline(im), "dark_balloon")

    im = new(48, 24)  # mina: 2 cuadros, luz apagada y encendida
    for f in range(2):
        one = new(24, 24)
        d = ImageDraw.Draw(one)
        for a in range(8):
            x, y = 11.5 + math.cos(a * math.pi / 4) * 10, 11.5 + math.sin(a * math.pi / 4) * 10
            d.line((11.5, 11.5, x, y), fill=METAL[1], width=3)
        d.ellipse((4, 4, 19, 19), fill=IRON[2])
        d.arc((4, 4, 19, 19), 170, 290, fill=IRON[0])
        d.ellipse((8, 8, 15, 15), fill=IRON[3])
        d.ellipse((9, 9, 14, 14), fill=HOT[0] if f else RED[2])
        im.paste(outline(one), (f * 24, 0))
    save(im, "mine")


def girder(d, x0, y0, x1, h):
    """Viga de celosía horizontal."""
    d.rectangle((x0, y0, x1, y0 + 3), fill=IRON[1])
    d.line((x0, y0, x1, y0), fill=IRON[0])
    d.rectangle((x0, y0 + h - 4, x1, y0 + h - 1), fill=IRON[1])
    d.line((x0, y0 + h - 1, x1, y0 + h - 1), fill=IRON[2])
    step = h - 6
    for k, x in enumerate(range(x0, x1 - step + 1, step)):
        a, b = (y0 + 4, y0 + h - 5) if k % 2 else (y0 + h - 5, y0 + 4)
        d.line((x, a, x + step, b), fill=IRON[2], width=2)


def cranes():
    """Brazo de grúa que apunta a la derecha; la punta a rayas avisa. El
    contrapeso va al otro extremo."""
    im = new(200, 24)
    d = ImageDraw.Draw(im)
    girder(d, 0, 2, 180, 20)
    d.rectangle((172, 1, 197, 22), fill=YELLOW)
    for k in range(-20, 28, 10):
        for j in range(22):
            x = 172 + k + j
            for w in range(5):
                if 172 <= x + w <= 197:
                    d.point((x + w, 1 + j), fill=IRON[3])
    save(outline(im), "crane")

    im = new(30, 24)  # un tramo del pilar: se repite hacia abajo
    d = ImageDraw.Draw(im)
    d.line((5, 0, 24, 12), fill=IRON[2], width=2)
    d.line((24, 12, 5, 24), fill=IRON[2], width=2)
    d.rectangle((3, 11, 26, 13), fill=IRON[1])
    for x in (1, 23):
        d.rectangle((x, 0, x + 5, 23), fill=IRON[1])
        d.line((x + 1, 0, x + 1, 23), fill=IRON[0])
        d.line((x + 5, 0, x + 5, 23), fill=IRON[2])
        d.line((x - 1 if x > 1 else 0, 0, x - 1 if x > 1 else 0, 23), fill=INK)
    d.line((7, 0, 7, 23), fill=INK)
    d.line((29, 0, 29, 23), fill=INK)
    save(im, "crane_mast")

    im = new(44, 52)  # cabina y pico, encima del pilar
    d = ImageDraw.Draw(im)
    d.line((22, 2, 9, 30), fill=IRON[1], width=3)
    d.line((22, 2, 35, 30), fill=IRON[1], width=3)
    d.line((15, 18, 29, 18), fill=IRON[2], width=2)
    d.rectangle((20, 1, 24, 4), fill=RED[1])
    d.rectangle((5, 30, 39, 50), fill=YELLOW)
    d.rectangle((5, 46, 39, 50), fill=(206, 146, 44, 255))
    d.rectangle((22, 33, 36, 42), fill=IRON[3])
    d.rectangle((23, 34, 29, 38), fill=HOT[0])
    save(outline(im), "crane_cab")

    im = new(26, 32)  # contrapeso
    d = ImageDraw.Draw(im)
    d.rectangle((1, 1, 24, 30), fill=STONE[1])
    d.line((1, 1, 24, 1), fill=STONE[0])
    d.rectangle((1, 25, 24, 30), fill=STONE[2])
    save(outline(im), "crane_weight")

    im = new(50, 14)  # zapata atornillada al techo
    d = ImageDraw.Draw(im)
    d.polygon(((9, 1), (40, 1), (48, 8), (1, 8)), fill=IRON[1])
    d.rectangle((1, 8, 48, 12), fill=IRON[2])
    for x in (5, 42):
        d.rectangle((x, 6, x + 2, 9), fill=YELLOW)
    save(outline(im), "crane_base")

    im = new(22, 26)  # gancho
    d = ImageDraw.Draw(im)
    d.rectangle((7, 1, 14, 8), fill=YELLOW)
    d.line((7, 5, 14, 5), fill=IRON[3])
    d.rectangle((10, 9, 11, 13), fill=METAL[1])
    d.arc((4, 11, 17, 24), -60, 200, fill=METAL[1], width=3)
    save(outline(im), "hook")

    im = new(48, 14)  # rejilla que se cae al pisarla
    d = ImageDraw.Draw(im)
    d.rectangle((1, 1, 46, 7), fill=IRON[1])
    d.line((1, 1, 46, 1), fill=IRON[0])
    for x in range(4, 45, 5):
        d.rectangle((x, 4, x + 2, 6), fill=IRON[3])
    for x in (4, 41):
        d.rectangle((x, 8, x + 2, 11), fill=YELLOW)
    save(outline(im), "grate")


def lit_window(d, x, y, w, h, on):
    d.rectangle((x - 1, y - 1, x + w, y + h), fill=IRON[3])
    for yy in range(y, y + h):
        c = HOT[0] if yy < y + h // 3 else HOT[1] if yy < y + h * 2 // 3 else HOT[2]
        d.line((x, yy, x + w - 1, yy), fill=c if on else (54, 50, 78, 255))
    for xx in range(x + w // 3, x + w - 1, max(2, w // 3)):
        d.line((xx, y, xx, y + h - 1), fill=IRON[3])
    d.line((x, y + h // 2, x + w - 1, y + h // 2), fill=IRON[3])


def building(name, w, pal, seed, lit=0.55):
    """Nave de ladrillo; el techo de chapa que se pisa es la fila 1."""
    rng = random.Random(seed)
    im = new(w + 12, TALL)
    d = ImageDraw.Draw(im)
    l, r = 6, w + 5
    d.rectangle((l, 14, r, TALL), fill=pal[1])
    for y in range(16, TALL, 4):
        d.line((l, y, r, y), fill=pal[2])
        for x in range(l + (y // 4 % 2) * 5, r, 10):
            d.line((x, y, x, y + 3), fill=pal[2])
            if rng.random() < 0.1:
                d.rectangle((x + 1, y + 1, min(r, x + 8), y + 3), fill=pal[0])
    d.rectangle((r - 6, 14, r, TALL), fill=pal[2])
    n = max(1, (w - 14) // 34)
    step = (r - l) / n
    for f in range(10):
        y = 34 + f * 52
        for i in range(n):
            cx = int(l + step * (i + 0.5))
            lit_window(d, cx - 8, y, 16, 22, rng.random() < lit)
            d.rectangle((cx - 10, y + 24, cx + 9, y + 25), fill=pal[0])
        d.rectangle((l, y + 36, r, y + 39), fill=IRON[2])
        d.line((l, y + 36, r, y + 36), fill=IRON[1])
        for x in range(l + 5, r, 11):
            d.point((x, y + 38), fill=IRON[0])
    # Tubería que baja por la pared.
    px = l + int(step) - 3 if n > 1 else l + 3
    d.rectangle((px, 20, px + 4, TALL), fill=BRASS[1])
    d.line((px, 20, px, TALL), fill=BRASS[0])
    d.line((px + 4, 20, px + 4, TALL), fill=BRASS[2])
    for y in range(44, TALL, 52):
        d.rectangle((px - 1, y, px + 5, y + 3), fill=BRASS[2])
    # Techo de chapa remachada con borde a rayas.
    d.rectangle((1, 1, w + 10, 10), fill=IRON[1])
    d.rectangle((1, 1, w + 10, 2), fill=METAL[0])
    for x in range(5, w + 8, 9):
        d.point((x, 5), fill=METAL[0])
        d.point((x, 6), fill=IRON[3])
    for x in range(16, w, 32):
        d.line((x, 3, x, 10), fill=IRON[2])
    d.rectangle((3, 11, w + 8, 15), fill=IRON[3])
    for x in range(3, w + 6, 10):
        d.polygon(((x + 2, 15), (x + 6, 15), (x + 8, 11), (x + 4, 11)), fill=YELLOW)
    outline(im)
    deepen(im, 110)
    save(im, name)


def props():
    im = new(64, 156)  # caldera sobre patas: por debajo se pasa caminando
    d = ImageDraw.Draw(im)
    for x in (8, 52):
        d.rectangle((x, 106, x + 3, 154), fill=IRON[2])
        d.line((x, 106, x, 154), fill=IRON[1])
    for a, b in ((11, 52), (52, 11)):
        d.line((a, 114, b, 150), fill=IRON[2])
    d.rectangle((5, 3, 58, 109), fill=(196, 104, 58, 255))
    d.rectangle((5, 3, 14, 109), fill=(226, 142, 82, 255))
    d.rectangle((46, 3, 58, 109), fill=(142, 66, 50, 255))
    for y in (3, 36, 74, 104):
        d.rectangle((4, y, 59, y + 4), fill=BRASS[1])
        d.line((4, y, 59, y), fill=BRASS[0])
        for x in range(8, 58, 8):
            d.point((x, y + 2), fill=BRASS[2])
    d.ellipse((20, 46, 43, 69), fill=IRON[3])
    d.ellipse((23, 49, 40, 66), fill=HOT[1])
    d.ellipse((26, 51, 35, 60), fill=HOT[0])
    d.line((31, 47, 31, 68), fill=IRON[3], width=2)
    d.line((21, 57, 42, 57), fill=IRON[3], width=2)
    save(outline(im), "boiler")

    im = new(120, 40)  # claraboya en dientes de sierra, adorno del techo
    d = ImageDraw.Draw(im)
    for k in range(4):
        x = 1 + k * 29
        d.polygon(((x, 38), (x, 10), (x + 28, 30), (x + 28, 38)), fill=IRON[2])
        d.line((x, 10, x + 28, 30), fill=IRON[0], width=2)
        d.rectangle((x + 2, 16, x + 7, 36), fill=HOT[1])
        d.rectangle((x + 2, 16, x + 7, 22), fill=HOT[0])
        d.line((x + 2, 26, x + 7, 26), fill=IRON[3])
    save(outline(im), "skylight")

    im = new(26, 60)  # chimenea pequeña
    d = ImageDraw.Draw(im)
    d.rectangle((5, 6, 20, 58), fill=BRICK[1])
    d.rectangle((5, 6, 7, 58), fill=BRICK[0])
    d.rectangle((16, 6, 20, 58), fill=BRICK[2])
    for y in range(12, 58, 5):
        d.line((5, y, 20, y), fill=BRICK[2])
    d.rectangle((3, 1, 22, 6), fill=IRON[1])
    d.line((3, 1, 22, 1), fill=IRON[0])
    d.rectangle((4, 24, 21, 27), fill=CREAM[1])
    save(outline(im), "stack")

    im = new(38, 34)  # cartel: por aquí se va a la chimenea
    d = ImageDraw.Draw(im)
    d.rectangle((17, 18, 20, 32), fill=IRON[1])
    d.rectangle((1, 1, 36, 19), fill=YELLOW)
    d.rectangle((3, 3, 34, 17), outline=IRON[3])
    d.rectangle((8, 9, 22, 11), fill=IRON[3])
    d.polygon(((22, 5), (30, 10), (22, 15)), fill=IRON[3])
    save(outline(im), "sign")


MOUTH_W, MOUTH_H = 92, 560


def chimney():
    """La chimenea grande. `chimney_back` es el hueco, por detrás de Sai, y
    `chimney` la pared de delante, por donde desaparece."""
    w, h = MOUTH_W, MOUTH_H
    im = new(w, 40)
    d = ImageDraw.Draw(im)
    d.ellipse((3, 2, w - 4, 20), fill=IRON[1])
    d.ellipse((9, 5, w - 10, 20), fill=(28, 18, 30, 255))
    d.ellipse((20, 11, w - 21, 20), fill=(92, 36, 36, 255))
    save(outline(im), "chimney_back")

    im = new(w, h)
    d = ImageDraw.Draw(im)
    d.rectangle((9, 12, w - 10, h), fill=BRICK[1])
    d.rectangle((9, 12, 18, h), fill=BRICK[0])
    d.rectangle((w - 28, 12, w - 10, h), fill=BRICK[2])
    for y in range(20, h, 6):
        d.line((9, y, w - 10, y), fill=BRICK[2])
        for x in range(12 + (y // 6 % 2) * 7, w - 12, 14):
            d.line((x, y, x, y + 5), fill=BRICK[2])
    for y in range(50, h, 76):
        d.rectangle((8, y, w - 9, y + 13), fill=CREAM[1])
        d.rectangle((w - 28, y, w - 9, y + 13), fill=CREAM[2])
        d.rectangle((8, y + 30, w - 9, y + 33), fill=IRON[2])
        d.line((8, y + 30, w - 9, y + 30), fill=IRON[1])
    d.rectangle((3, 10, w - 4, 22), fill=IRON[1])
    d.pieslice((3, 12, w - 4, 32), 0, 180, fill=IRON[1])
    d.ellipse((3, 1, w - 4, 19), fill=(0, 0, 0, 0))
    d.arc((3, 2, w - 4, 20), 0, 180, fill=METAL[0], width=2)
    for x in range(12, w - 10, 11):
        d.point((x, 24 - abs(x - w // 2) // 12), fill=METAL[0])
    outline(im)
    # El borde de atrás es del otro dibujo: aquí el hueco queda limpio.
    for y in range(0, 12):
        for x in range(w):
            if y < 11 and ((x - w / 2 + 0.5) / (w / 2 - 4)) ** 2 + ((y - 10) / 9) ** 2 < 1:
                im.putpixel((x, y), (0, 0, 0, 0))
    deepen(im, 150)
    save(im, "chimney")


def gear(d, cx, cy, r, a, c, hole):
    teeth = 12 if r > 12 else 6
    for k in range(teeth):
        t = a + 2 * math.pi * k / teeth
        x, y = cx + math.cos(t) * r, cy + math.sin(t) * r
        d.ellipse((x - 2, y - 2, x + 2, y + 2), fill=c)
    d.ellipse((cx - r + 1, cy - r + 1, cx + r - 1, cy + r - 1), fill=c)
    d.ellipse((cx - r * 0.55, cy - r * 0.55, cx + r * 0.55, cy + r * 0.55), fill=hole)
    for k in range(3):
        t = a + math.pi * k / 3
        dx, dy = math.cos(t) * r * 0.6, math.sin(t) * r * 0.6
        d.line((cx - dx, cy - dy, cx + dx, cy + dy), fill=c, width=2)


def background(name, h, seed, sizes, haze, t, gears):
    """Tira de BG_W px que se repite: naves con dientes de sierra, chimeneas
    humeantes y engranajes que giran."""
    rng = random.Random(seed)
    wmin, wmax, hmin, hmax = sizes
    c = lambda col: mix(col, haze, t)
    items, x = [], 0
    while x < BG_W:
        w = min(rng.randint(wmin, wmax), BG_W - x)
        if BG_W - x - w < wmin:
            w = BG_W - x
        items.append((x, w, rng.randint(hmin, hmax), rng.choice((BRICK, SOOTY, IRON[1:])), rng.random(), rng.randint(0, 999)))
        x += w
    im = new(BG_W, h)
    d = ImageDraw.Draw(im)
    smokes, wheels = [], []
    for x, w, hh, pal, kind, s in items:
        r2 = random.Random(s)
        y = h - hh
        for k in range(r2.randint(1, 2)):  # chimeneas
            sw = max(5, w // 8)
            sx = x + r2.randint(3, max(4, w - sw - 3))
            sh = r2.randint(hh // 3, hh * 2 // 3)
            d.rectangle((sx, y - sh, sx + sw, y), fill=c(BRICK[1]))
            d.rectangle((sx + sw * 2 // 3, y - sh, sx + sw, y), fill=c(BRICK[2]))
            d.rectangle((sx - 1, y - sh, sx + sw + 1, y - sh + 2), fill=c(IRON[1]))
            d.rectangle((sx, y - sh + 7, sx + sw, y - sh + 9), fill=c(CREAM[2]))
            smokes.append((sx + sw / 2, y - sh, r2.random() * 6, max(3, sw // 2)))
        d.rectangle((x, y, x + w - 1, h), fill=c(pal[1]))
        d.rectangle((x + w - max(2, w // 7), y, x + w - 1, h), fill=c(pal[2]))
        if kind < 0.65:  # dientes de sierra
            tooth = max(10, w // 4)
            for tx in range(x, x + w - tooth + 1, tooth):
                d.polygon(((tx, y), (tx, y - tooth * 2 // 3), (tx + tooth - 1, y)), fill=c(pal[1]))
                d.line((tx, y - tooth * 2 // 3, tx + tooth - 1, y), fill=c(pal[0]))
                d.rectangle((tx + 1, y - tooth // 3, tx + 2, y - 1), fill=mix(HOT[1], haze, t * 0.4))
        else:
            d.rectangle((x - 1, y - 3, x + w, y), fill=c(IRON[1]))
        ww = 3 if w < 50 else 6
        for wy in range(y + 7, h - 4, ww * 3 + 3):
            for wx in range(x + 5, x + w - ww - 4, ww * 2 + 2):
                lit = r2.random() < 0.4
                d.rectangle((wx, wy, wx + ww - 1, wy + ww + 2), fill=mix(HOT[1], haze, t * 0.45) if lit else c(IRON[3]))
        if w > 44 and kind > 0.3:
            r = min(w // 4, hh // 4, 26)
            wheels.append((x + w // 2, y + r + 8, r, 1 if s % 2 else -1))
    frames = []
    for f in range(FRAMES):
        fr = new(BG_W, h)
        for x, y, s, size in smokes:
            for ox in (-BG_W, 0, BG_W):
                smoke(fr, x + ox, y, max(32, min(96, int(y) // 16 * 16)), f, s, size, 0.6)
        fr.alpha_composite(im)
        fd = ImageDraw.Draw(fr)
        for x, y, r, way in wheels:
            # En FRAMES cuadros avanza un diente: el bucle encaja. Tres radios
            # cada 60 grados, así que los dientes son múltiplo de seis.
            fd.ellipse((x - r - 3, y - r - 3, x + r + 3, y + r + 3), fill=c(IRON[3]))
            gear(fd, x, y, r, way * f / FRAMES * math.pi / 3, c(BRASS[1]), c(IRON[3]))
        frames.append(fr)
    save(stack(frames), name)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    clouds()
    sky_enemies()
    cranes()
    building("roof_384", 384, BRICK, 1)
    building("roof_96", 96, SOOTY, 2)
    building("roof_160", 160, BRICK, 3)
    building("roof_128", 128, SOOTY, 4)
    building("tower_64", 64, BRICK, 5, 0.7)
    props()
    chimney()
    background("bg_far", 130, 7, (26, 52, 20, 46), (126, 92, 116), 0.66, False)
    background("bg_mid", 160, 12, (44, 78, 36, 74), (92, 62, 92), 0.5, True)
    background("bg_near", 230, 23, (70, 120, 60, 110), (56, 38, 66), 0.68, True)
