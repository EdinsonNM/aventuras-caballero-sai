#!/usr/bin/env python3
"""Dibuja el pueblo del nivel 6 (pixel art propio): calle de adoquines, casas
destruidas y en llamas cuyo tejado se pisa, puesto del mercado, torre del reloj, farola, arco de
entrada, muelle y las tres vistas del pueblo ardiendo que van en el fondo.

Las casas y las vistas llevan FRAMES cuadros, uno debajo de otro, con el fuego
y el humo en movimiento; la animación encaja al repetirse.

    python3 tools/art/draw_town.py

Crea assets/sprites/town/*.png. El tileset sale del de la Pradera de Lumen.
"""
import math
import os
import random

from PIL import Image, ImageDraw

SPR = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "sprites")
OUT = os.path.join(SPR, "town")
INK = (30, 20, 28, 255)
WOOD = [(176, 104, 54, 255), (132, 74, 40, 255), (90, 48, 32, 255)]
CREAM = [(250, 226, 184, 255), (232, 200, 154, 255), (200, 160, 122, 255)]
ROSE = [(244, 196, 172, 255), (224, 166, 144, 255), (190, 128, 116, 255)]
SKY = [(204, 220, 226, 255), (174, 194, 208, 255), (136, 156, 178, 255)]
STONE = [(178, 178, 190, 255), (142, 142, 158, 255), (104, 102, 122, 255), (76, 72, 94, 255)]
RED = [(246, 112, 66, 255), (214, 70, 48, 255), (158, 42, 44, 255)]
BLUE = [(98, 152, 214, 255), (62, 108, 178, 255), (42, 72, 130, 255)]
GREEN = [(104, 178, 122, 255), (62, 134, 96, 255), (40, 92, 78, 255)]
PURPLE = [(178, 122, 204, 255), (134, 82, 166, 255), (92, 54, 124, 255)]
GLASS = [(255, 238, 140, 255), (255, 200, 70, 255)]
WHITE = (255, 248, 232, 255)
BG_W = 384
FRAMES = 8
SOOT = (40, 26, 32, 255)
FIRE = [(255, 240, 150, 255), (255, 188, 60, 255), (248, 118, 36, 255), (206, 58, 34, 255)]
SMOKE = [(96, 82, 92), (70, 58, 70)]


def flame(im, cx, base, w, h, frame, seed, tint=lambda c: c):
    """Llama de w x h px con la base en (cx, base): lenguas que suben y bajan."""
    px = im.load()
    for x in range(-(w // 2), w - w // 2):
        edge = 1 - abs(x + 0.5) / (w / 2 + 0.5)
        a = 2 * math.pi * frame / FRAMES
        tall = h * edge ** 0.7 * (0.72 + 0.28 * math.sin(a + x * 1.3 + seed))
        lean = math.sin(a + seed) * 1.5
        for k in range(int(tall)):
            q = (int(cx + x + lean * k / h), base - k)
            if not (0 <= q[0] < im.width and 0 <= q[1] < im.height):
                continue
            t = k / max(1.0, tall) + (1 - edge) * 0.5
            px[q] = tint(FIRE[0 if t < 0.3 else 1 if t < 0.6 else 2 if t < 0.9 else 3])


def smoke(im, cx, base, height, frame, seed, size, alpha):
    """Columna de humo que sube: cada bocanada avanza hasta la siguiente."""
    layer = new(im.width, im.height)
    d = ImageDraw.Draw(layer)
    gap = 16
    for i in range(height // gap):
        rise = (i + frame / FRAMES) * gap
        t = rise / height
        r = size * (0.5 + t)
        x = cx + t * t * 16 + math.sin(rise * 0.12 + seed) * 2
        y = base - rise
        c = SMOKE[1 if t < 0.4 else 0]
        d.ellipse((round(x - r), round(y - r), round(x + r), round(y + r)), fill=c + (int(alpha * (1 - t) * 255),))
    im.alpha_composite(layer)


def stack(frames):
    out = new(frames[0].width, frames[0].height * len(frames))
    for i, f in enumerate(frames):
        out.paste(f, (0, i * f.height))
    return out


def new(w, h):
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def outline(img):
    src = img.copy().load()
    b = img.load()
    for y in range(img.height):
        for x in range(img.width):
            if src[x, y][3]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                q = (x + dx, y + dy)
                if 0 <= q[0] < img.width and 0 <= q[1] < img.height and src[q][3]:
                    b[x, y] = INK
                    break
    return img


def tileset():
    """Mismas casillas (y colisiones) que la pradera; cambian el suelo (4,0) y
    (4,1), que pasa a ser calle de adoquines, y el relleno (12,0) y (13,0)."""
    img = Image.open(os.path.join(SPR, "world_tileset.png")).convert("RGBA")
    d = ImageDraw.Draw(img)

    def stones(ox, oy, rows, pal, mortar):
        d.rectangle((ox, oy, ox + 15, oy + 15), fill=mortar)
        for y0, h, xs in rows:
            for x0, x1, c in xs:
                d.rectangle((ox + x0, oy + y0, ox + x1, oy + y0 + h - 1), fill=pal[c])
                d.line((ox + x0, oy + y0, ox + x1 - 1, oy + y0), fill=pal[max(0, c - 1)])

    street = [(214, 196, 178, 255), (182, 160, 150, 255), (150, 128, 128, 255), (118, 98, 108, 255)]
    stones(64, 0, [(2, 6, [(0, 6, 1), (8, 14, 1)]), (9, 6, [(0, 2, 2), (4, 10, 2), (12, 15, 2)])], street, (72, 54, 66, 255))
    d.line((64, 0, 79, 0), fill=INK)
    d.line((64, 1, 79, 1), fill=street[0])
    wall = [(140, 112, 116, 255), (112, 86, 98, 255), (94, 70, 86, 255), (80, 58, 76, 255)]
    stones(64, 16, [(0, 7, [(0, 6, 1), (8, 14, 2)]), (8, 7, [(0, 2, 2), (4, 11, 1), (13, 15, 2)])], wall, (62, 44, 60, 255))
    fill = [(92, 68, 84, 255), (80, 58, 76, 255), (74, 54, 72, 255), (70, 50, 68, 255)]
    stones(192, 0, [(0, 7, [(0, 6, 2), (8, 14, 2)]), (8, 7, [(0, 2, 2), (4, 11, 2), (13, 15, 2)])], fill, (62, 44, 60, 255))
    stones(208, 0, [(0, 7, [(0, 6, 1), (8, 14, 2)]), (8, 7, [(0, 2, 2), (4, 11, 1), (13, 15, 2)])], fill, (62, 44, 60, 255))
    img.save(os.path.join(OUT, "town_tileset.png"))


def window(d, x, y, w=12, h=13, shutters=None):
    if shutters:
        for sx in (x - 5, x + w + 1):
            d.rectangle((sx, y, sx + 3, y + h - 1), fill=shutters[1])
            for k in range(y + 1, y + h - 1, 3):
                d.line((sx, k, sx + 3, k), fill=shutters[2])
    d.rectangle((x, y, x + w - 1, y + h - 1), fill=WOOD[2])
    d.rectangle((x + 1, y + 1, x + w - 2, y + h - 2), fill=GLASS[1])
    d.rectangle((x + 1, y + 1, x + w - 2, y + 4), fill=GLASS[0])
    d.line((x + w // 2, y + 1, x + w // 2, y + h - 2), fill=WOOD[1])
    d.line((x + 1, y + h // 2, x + w - 2, y + h // 2), fill=WOOD[1])
    d.line((x - 1, y + h, x + w, y + h), fill=WOOD[0])


def roof(d, w, y0, h, pal, rng):
    """Tejado plano por arriba (la cumbre, donde se pisa) y con aleros."""
    for k in range(h):
        ins = max(0, 7 - k * 8 // h)
        c = pal[1]
        if k < 3:
            c = pal[0]
        elif k % 6 == 2:
            c = pal[2]
        d.line((1 + ins, y0 + k, w - 2 - ins, y0 + k), fill=c)
        if k >= 3 and k % 6 != 2:
            for x in range(1 + ins + (k // 6 % 2) * 4, w - 2 - ins, 8):
                d.point((x, y0 + k), fill=pal[2])
            if k % 6 == 3:
                for _ in range(w // 14):
                    x = rng.randint(2 + ins, w - 8 - ins)
                    d.line((x, y0 + k, x + 3, y0 + k), fill=pal[0])
    d.rectangle((1, y0 + h - 2, w - 2, y0 + h - 1), fill=WOOD[2])


def broken_window(im, x, y, w, h, burning, rng):
    """Ventana sin cristales, con hollín encima; burning = arde por dentro."""
    px = im.load()
    for k in range(9):  # hollín
        for sx in range(x - 1, x + w + 1):
            q = (sx, y - 1 - k)
            if q[1] >= 0 and px[q][3] and rng.random() > k / 9:
                px[q] = mix(px[q], SOOT[:3], 0.6)
    d = ImageDraw.Draw(im)
    d.rectangle((x + 1, y + 1, x + w - 2, y + h - 2), fill=FIRE[3] if burning else SOOT)
    if burning:
        d.rectangle((x + 2, y + 5, x + w - 3, y + h - 2), fill=FIRE[2])
    d.line((x + 1, y + 2, x + 4, y + 5), fill=WOOD[1])  # marco partido
    d.line((x + w - 3, y + h - 6, x + w - 5, y + h - 2), fill=WOOD[1])


def ruin(im, w, top, rh, h, windows, rng):
    """Agujeros en el tejado (nunca en la cumbre, que se pisa), esquinas
    caídas, grietas y ventanas rotas. Devuelve dónde salen las llamas."""
    px = im.load()
    fires = []
    side = rng.choice((0, 1))
    for k in range(9, rh + 5):  # esquina del tejado caída
        for x in range(4 + (k - 9) * 3 // 5 + rng.randint(0, 2)):
            px[(w - 1 - x) if side else x, top + k] = (0, 0, 0, 0)
    for i in range(w // 40):
        cx = int(w * (i + 0.5) / (w // 40)) + rng.randint(-6, 6)
        r = rng.randint(9, 12)
        for y in range(top + 6, top + rh - 2):
            e = 1 - abs(y - (top + 15)) / 11
            half = int(r * max(0, e) ** 0.6 + rng.randint(-1, 1))
            for x in range(cx - half, cx + half):
                if 4 < x < w - 5 and px[x, y][3]:
                    # Vigas quemadas que asoman por el agujero.
                    px[x, y] = WOOD[2] if (x - cx) % 7 == 0 or y == top + 13 else SOOT
        fires.append((cx, top + rh - 3, r + 3, 17))
    order = list(windows)
    rng.shuffle(order)
    burning = order[:max(1, len(order) // 2)]
    for win in windows:
        broken_window(im, *win, win in burning, rng)
        if win in burning:
            fires.append((win[0] + win[2] // 2, win[1] + win[3] - 2, win[2] - 1, 15))
    for _ in range(w // 24):  # grietas
        x, y = rng.randint(14, w - 15), rng.randint(top + rh + 6, h - 18)
        for _ in range(9):
            if px[x, y][3]:
                px[x, y] = SOOT
            x, y = min(w - 9, max(8, x + rng.choice((-1, 0, 1)))), y + 1
    return fires


def house(name, w, floors, pal, wall, seed, chimney=True):
    """Pies en la base del dibujo. La cumbre queda a floors * 32 + 26."""
    rng = random.Random(seed)
    top = 14  # sitio para la chimenea
    rh, fh = 26, 32
    h = top + rh + floors * fh
    im = new(w, h)
    d = ImageDraw.Draw(im)
    windows = []
    l, r = 6, w - 7
    d.rectangle((l, top + rh - 1, r, h - 2), fill=wall[0])
    d.rectangle((r - 7, top + rh, r, h - 2), fill=wall[1])
    d.rectangle((l, top + rh, r, top + rh + 3), fill=wall[2])
    for f in range(floors):
        y1 = h - 2 - f * fh
        y0 = y1 - fh + 1
        if f:
            d.rectangle((l, y1 - 1, r, y1 + 2), fill=WOOD[1])
            d.line((l, y1 - 1, r, y1 - 1), fill=WOOD[0])
        for x in (l, r - 2):
            d.rectangle((x, y0, x + 2, y1), fill=WOOD[1])
            d.line((x, y0, x, y1), fill=WOOD[0])
        n = (w - 20) // 24
        step = (r - l) / n
        door = rng.randrange(n) if f == 0 else -1
        for i in range(n):
            cx = int(l + step * (i + 0.5))
            if i:
                x = int(l + step * i)
                d.rectangle((x, y0, x + 1, y1), fill=WOOD[1])
                if f and rng.random() < 0.6:  # vigas cruzadas
                    for k in range(8):
                        d.rectangle((x + 2 + k, y1 - 9 + k, x + 3 + k, y1 - 9 + k), fill=WOOD[1])
            if i == door:
                d.rectangle((cx - 9, y1 - 24, cx + 8, y1), fill=STONE[2])
                d.rectangle((cx - 7, y1 - 22, cx + 6, y1), fill=WOOD[1])
                d.line((cx - 5, y1 - 24, cx + 4, y1 - 24), fill=STONE[1])
                for k in (-4, 0, 4):
                    d.line((cx + k, y1 - 21, cx + k, y1), fill=WOOD[2])
                d.rectangle((cx + 3, y1 - 11, cx + 4, y1 - 10), fill=GLASS[1])
            else:
                window(d, cx - 6, y0 + 8, shutters=pal if step > 25 else None)
                windows.append((cx - 6, y0 + 8, 12, 13))
        if f == 0:
            for x in range(l, r, 8):  # zócalo de piedra
                if door >= 0 and abs(x + 4 - int(l + step * (door + 0.5))) < 12:
                    continue
                c = rng.choice((1, 1, 2))
                d.rectangle((x, y1 - 5, min(r, x + 6), y1), fill=STONE[c])
                d.line((x, y1 - 5, min(r, x + 5), y1 - 5), fill=STONE[c - 1])
    if chimney:
        x = rng.choice((14, w - 26))
        d.rectangle((x, 3, x + 9, top + 3), fill=STONE[1])
        d.rectangle((x + 6, 3, x + 9, top + 3), fill=STONE[2])
        d.rectangle((x - 1, 1, x + 10, 3), fill=STONE[0])
    roof(d, w, top, rh, pal, rng)
    fires = ruin(im, w, top, rh, h, windows, rng)
    outline(im)
    frames = []
    for f in range(FRAMES):
        fr = im.copy()
        for i, (x, y, fw, fh) in enumerate(fires):
            flame(fr, x, y, fw, fh, f, i * 2.1)
        frames.append(fr)
    stack(frames).save(os.path.join(OUT, name + ".png"))


def stall():
    """Puesto del mercado: el toldo se pisa a 36 px del suelo."""
    w, h = 64, 37
    im = new(w, h)
    d = ImageDraw.Draw(im)
    for x in (6, w - 9):
        d.rectangle((x, 8, x + 2, h - 2), fill=WOOD[1])
        d.line((x, 8, x, h - 2), fill=WOOD[0])
    d.rectangle((4, 22, w - 5, h - 2), fill=WOOD[1])
    d.rectangle((3, 21, w - 4, 23), fill=WOOD[0])
    for x in range(10, w - 6, 9):
        d.line((x, 24, x, h - 2), fill=WOOD[2])
    rng = random.Random(3)
    for x in range(10, w - 12, 5):  # fruta
        c = rng.choice((RED, GREEN, [GLASS[0], GLASS[1]]))
        d.rectangle((x, 17, x + 3, 20), fill=c[1])
        d.point((x + 1, 17), fill=c[0])
    for i, x in enumerate(range(1, w - 1, 8)):  # toldo a rayas
        c = RED if i % 2 else [WHITE, (232, 214, 198, 255), (200, 176, 168, 255)]
        x1 = min(w - 2, x + 7)
        d.rectangle((x, 1, x1, 10), fill=c[1])
        d.rectangle((x, 1, x1, 3), fill=c[0])
        d.rectangle((x + 1, 11, x1 - 1, 12), fill=c[2])
    outline(im).save(os.path.join(OUT, "stall.png"))


def clock_tower():
    """Torre del reloj: la terraza se pisa a 170 px del suelo."""
    w, h, top = 72, 214, 44
    im = new(w, h)
    d = ImageDraw.Draw(im)
    rng = random.Random(8)
    d.rectangle((10, top + 8, 61, h - 2), fill=STONE[1])
    d.rectangle((50, top + 8, 61, h - 2), fill=STONE[2])
    for _ in range(80):
        x, y = rng.randint(11, 53), rng.randrange(top + 14, h - 6, 6)
        d.rectangle((x, y, x + 6, y + 3), fill=rng.choice((STONE[0], STONE[2], STONE[1])))
    d.rectangle((2, top, 69, top + 8), fill=STONE[0])
    d.rectangle((2, top + 6, 69, top + 8), fill=STONE[2])
    for x in (16, 54):  # campanario
        d.rectangle((x, 22, x + 2, top - 1), fill=WOOD[1])
    for k in range(20):
        d.line((36 - 2 - k * 13 // 10, 2 + k, 35 + 2 + k * 13 // 10, 2 + k), fill=BLUE[2] if k % 5 == 4 else BLUE[0 if k % 5 == 0 else 1])
    d.rectangle((32, 28, 39, 35), fill=GLASS[1])
    d.rectangle((30, 35, 41, 37), fill=GLASS[1])
    d.line((32, 28, 32, 35), fill=GLASS[0])
    d.line((36, 22, 36, 28), fill=WOOD[2])
    cy = top + 34
    d.ellipse((20, cy - 16, 51, cy + 15), fill=WOOD[1])
    d.ellipse((23, cy - 13, 48, cy + 12), fill=WHITE)
    for x, y in ((35, cy - 12), (35, cy + 9), (25, cy - 1), (45, cy - 1)):
        d.rectangle((x, y, x + 1, y + 1), fill=INK)
    d.line((36, cy, 36, cy - 9), fill=INK)
    d.line((36, cy, 42, cy + 3), fill=RED[1])
    window(d, 30, top + 66)
    window(d, 30, top + 96)
    d.rectangle((25, h - 32, 46, h - 2), fill=STONE[3])
    d.rectangle((28, h - 29, 43, h - 2), fill=WOOD[1])
    for x in (32, 36, 40):
        d.line((x, h - 28, x, h - 2), fill=WOOD[2])
    outline(im).save(os.path.join(OUT, "clock_tower.png"))


def small_things():
    im = new(14, 48)  # farola
    d = ImageDraw.Draw(im)
    d.rectangle((6, 14, 7, 46), fill=STONE[3])
    d.rectangle((4, 43, 9, 46), fill=STONE[2])
    d.rectangle((3, 4, 10, 13), fill=GLASS[1])
    d.rectangle((5, 5, 8, 11), fill=GLASS[0])
    d.rectangle((2, 2, 11, 3), fill=STONE[2])
    d.rectangle((3, 13, 10, 14), fill=STONE[2])
    outline(im).save(os.path.join(OUT, "lamp.png"))

    im = new(48, 84)  # muelle: se pisa en y=1
    d = ImageDraw.Draw(im)
    for x in (6, 37):
        d.rectangle((x, 6, x + 4, 82), fill=WOOD[1])
        d.line((x, 6, x, 82), fill=WOOD[0])
        d.line((x + 4, 6, x + 4, 82), fill=WOOD[2])
    for k in range(26):
        d.rectangle((11 + k, 12 + k, 12 + k, 14 + k), fill=WOOD[2])
    d.rectangle((1, 1, 46, 7), fill=WOOD[1])
    d.rectangle((1, 1, 46, 2), fill=WOOD[0])
    for x in range(9, 46, 9):
        d.line((x, 1, x, 7), fill=WOOD[2])
    outline(im).save(os.path.join(OUT, "dock.png"))

    im = new(112, 100)  # arco de entrada con banderas rojas
    d = ImageDraw.Draw(im)
    rng = random.Random(6)
    for x0 in (4, 84):
        d.rectangle((x0, 22, x0 + 23, 98), fill=STONE[1])
        d.rectangle((x0 + 18, 22, x0 + 23, 98), fill=STONE[2])
        for _ in range(26):
            x, y = x0 + rng.randint(1, 16), rng.randrange(26, 94, 6)
            d.rectangle((x, y, x + 5, y + 3), fill=rng.choice((STONE[0], STONE[2])))
        for k in range(18):
            d.line((x0 + 11 - k * 13 // 17, 4 + k, x0 + 12 + k * 13 // 17, 4 + k), fill=RED[2] if k % 5 == 4 else RED[1])
        d.polygon(((x0 + 6, 44), (x0 + 17, 44), (x0 + 17, 66), (x0 + 11, 60), (x0 + 6, 66)), fill=RED[1])
        d.ellipse((x0 + 9, 49, x0 + 14, 54), fill=GLASS[1])
    d.rectangle((28, 30, 83, 42), fill=WOOD[1])
    d.rectangle((28, 30, 83, 32), fill=WOOD[0])
    for x in range(36, 83, 9):
        d.line((x, 33, x, 42), fill=WOOD[2])
    outline(im).save(os.path.join(OUT, "gate.png"))


def mix(c, haze, t):
    return tuple(round(a + (b - a) * t) for a, b in zip(c[:3], haze)) + (255,)


def background(name, h, seed, sizes, haze, t, extra=None, burn=0.5):
    """Tira de BG_W px que se repite: casas en ruinas, sin borde y desteñidas
    por la distancia. burn = parte de las casas que arde. Lo que se sale por un
    lado entra por el otro."""
    rng = random.Random(seed)
    im = new(BG_W, h)
    d = ImageDraw.Draw(im)
    wmin, wmax, hmin, hmax = sizes
    items = []
    x = 0
    while x < BG_W:
        w = rng.randint(wmin, wmax)
        items.append((x, w, rng.randint(hmin, hmax), rng.choice((RED, RED, BLUE, GREEN, PURPLE)), rng.choice((CREAM, ROSE, SKY)), rng.random()))
        x += w - rng.randint(0, 3)
    order = list(items)
    rng.shuffle(order)
    if extra:
        extra(d, h, lambda c: mix(c, haze, t))
    fires, smokes = [], []
    soot = mix(SOOT, haze, t * 0.7)
    for x0, w, hh, pal, wall, kind in order:
        for ox in (0, -BG_W):
            x = x0 + ox
            if x + w < 0:
                continue
            r2 = random.Random(int(kind * 1e6))
            burning = r2.random() < burn
            y = h - hh
            rh = max(6, w * 2 // 5)
            d.rectangle((x, y, x + w - 1, h), fill=mix(wall[1], haze, t))
            d.rectangle((x + w - max(2, w // 6), y, x + w - 1, h), fill=mix(wall[2], haze, t))
            for k in range(rh):  # tejado: hastial o de lado
                ins = (rh - 1 - k) * (w // 2) // rh if kind < 0.45 else max(0, (rh - 1 - k) // 2)
                c = pal[0] if k < 1 else (pal[2] if k % 4 == 3 else pal[1])
                d.line((x - 2 + ins, y - rh + k, x + w + 1 - ins, y - rh + k), fill=mix(c, haze, t))
            # Mordisco dentado en el tejado: se ven las vigas quemadas.
            cx = x + r2.randint(w // 4, w * 3 // 4)
            half = r2.randint(w // 5, w // 3)
            for bx in range(cx - half, cx + half + 1):
                deep = int((1 - abs(bx - cx) / (half + 1)) * rh * 1.5) + r2.randint(0, 2)
                for by in range(y - rh, min(h, y - rh + deep)):
                    if 0 <= bx < BG_W and by >= 0:
                        if by < y - rh // 3 and by < y - rh + deep - 3:
                            im.putpixel((bx, by), (0, 0, 0, 0))
                        else:
                            im.putpixel((bx, by), soot)
            for bx in range(cx - half + 2, cx + half, 5):
                d.line((bx, y - rh // 2, bx, y + 1), fill=soot)
            ww = 2 if w < 24 else 4
            for wy in range(y + 4, h - 4, ww * 3 + 2):
                for wx in range(x + 4, x + w - ww - 2, ww * 2 + 3):
                    lit = burning and r2.random() < 0.5
                    d.rectangle((wx, wy, wx + ww - 1, wy + ww + 1), fill=mix(FIRE[2], haze, t * 0.3) if lit else soot)
                    if lit and ww > 2 and r2.random() < 0.5:
                        fires.append((wx + 2, wy + ww + 1, 5, 9, r2.random() * 6))
            if burning:
                fires.append((cx, y + 2, half * 2, rh + w // 5, r2.random() * 6))
                smokes.append((cx, y - rh // 2, r2.random() * 6, max(3, w // 6)))
    frames = []
    for f in range(FRAMES):
        fr = new(BG_W, h)
        for x, y, s, size in smokes[::2]:
            for ox in (-BG_W, 0, BG_W):
                smoke(fr, x + ox, y, max(32, min(96, y // 16 * 16)), f, s, size, 0.55)
        fr.alpha_composite(im)
        for x, y, fw, fh, s in fires:
            for ox in (-BG_W, 0, BG_W):
                flame(fr, x + ox, y, fw, fh, f, s, lambda c: mix(c, haze, t * 0.35))
        frames.append(fr)
    stack(frames).save(os.path.join(OUT, name + ".png"))


def far_extra(d, h, c):
    """Castillo del otro reino, con banderas rojas, sobre su loma."""
    for k in range(46):
        half = 34 + k * 2
        d.line((230 - half, h - 46 + k, 230 + half, h - 46 + k), fill=c(GREEN[2]))
    base = h - 44
    for x, w, hh in ((196, 14, 34), (252, 14, 34), (212, 38, 24), (222, 18, 48)):
        d.rectangle((x, base - hh, x + w, base), fill=c(STONE[1]))
        d.rectangle((x + w - 3, base - hh, x + w, base), fill=c(STONE[2]))
        if w != 38:
            for k in range(14):
                d.line((x + w // 2 - k * (w // 2 + 2) // 13, base - hh - 14 + k, x + w // 2 + k * (w // 2 + 2) // 13, base - hh - 14 + k), fill=c(RED[2]))
            d.line((x + w // 2, base - hh - 22, x + w // 2, base - hh - 14), fill=c(WOOD[2]))
            d.rectangle((x + w // 2 + 1, base - hh - 22, x + w // 2 + 7, base - hh - 19), fill=c(RED[1]))
        d.rectangle((x + w // 2 - 1, base - hh + 7, x + w // 2 + 1, base - hh + 11), fill=GLASS[1])


def mid_extra(d, h, c):
    """Iglesia y torre del reloj que asoman sobre los tejados."""
    for x, w, hh, p in ((86, 18, 74, BLUE), (292, 16, 64, RED)):
        d.rectangle((x, h - hh, x + w, h), fill=c(STONE[0]))
        d.rectangle((x + w - 4, h - hh, x + w, h), fill=c(STONE[1]))
        for k in range(22):
            s = k * (w // 2 + 2) // 21
            d.line((x + w // 2 - s, h - hh - 22 + k, x + w // 2 + s, h - hh - 22 + k), fill=c(p[1] if k % 5 else p[2]))
        d.ellipse((x + 4, h - hh + 5, x + w - 5, h - hh + 5 + w - 9), fill=c(WHITE))
        d.line((x + w // 2, h - hh + 9, x + w // 2, h - hh + 6), fill=c(INK))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    tileset()
    house("house_1", 96, 1, RED, CREAM, 11)
    house("house_2", 96, 2, BLUE, CREAM, 22)
    house("house_3", 80, 3, GREEN, ROSE, 33)
    house("house_4", 112, 2, RED, SKY, 47)
    house("house_5", 80, 1, PURPLE, CREAM, 52)
    stall()
    clock_tower()
    small_things()
    background("bg_far", 130, 5, (9, 16, 10, 24), (196, 160, 176), 0.6, far_extra, 0.3)
    background("bg_mid", 130, 14, (18, 30, 24, 46), (180, 134, 150), 0.46, mid_extra, 0.4)
    background("bg_near", 230, 25, (32, 50, 120, 146), (138, 100, 122), 0.4, None, 0.6)
