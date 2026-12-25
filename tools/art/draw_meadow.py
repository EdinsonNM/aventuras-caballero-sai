#!/usr/bin/env python3
"""Dibuja la pradera del otro reino (nivel 5): tileset dorado, paja que hace
rebotar, molino de viento y el caballero mensajero (pixel art propio).

    python3 tools/art/draw_meadow.py

Crea assets/sprites/meadow/*.png y assets/sprites/village/villager_messenger.png.
El tileset sale del de la Pradera de Lumen y el mensajero, de las hojas de Sai
con la armadura roja y sin espada.
"""
import colorsys
import os
import random

from PIL import Image, ImageDraw

SPR = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "sprites")
OUT = os.path.join(SPR, "meadow")
INK = (34, 20, 24, 255)
STRAW = [(255, 226, 120, 255), (240, 186, 66, 255), (200, 134, 44, 255), (150, 92, 36, 255)]
WOOD = [(196, 124, 62, 255), (158, 92, 44, 255), (112, 62, 32, 255)]
WALL = [(250, 236, 208, 255), (226, 202, 168, 255), (188, 158, 132, 255)]
RED = [(224, 74, 62, 255), (176, 44, 52, 255), (126, 30, 46, 255)]
CLOTH = [(255, 246, 226, 255), (230, 208, 180, 255)]
SKIN = (253, 212, 172, 255)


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
    """Mismo atlas que la Pradera de Lumen (mismas colisiones) más dos
    cuadros de tierra rojiza sin bordes, (12,0) y (13,0)."""
    img = Image.open(os.path.join(SPR, "world_tileset.png")).convert("RGBA")
    rng = random.Random(5)
    base, dark, light = (142, 70, 66, 255), (118, 54, 58, 255), (166, 90, 78, 255)
    for t in range(2):
        ox = (12 + t) * 16
        ImageDraw.Draw(img).rectangle((ox, 0, ox + 15, 15), fill=base)
        for _ in range(9 if t == 0 else 14):
            x, y = rng.randrange(1, 13), rng.randrange(1, 14)
            c = rng.choice((dark, dark, light))
            for dx in range(rng.choice((1, 2, 3))):
                img.putpixel((ox + x + dx, y), c)
    img.save(os.path.join(OUT, "meadow_tileset.png"))


def hay():
    """Rollo de paja: cuadro 0 normal, 1 aplastado, 2 estirado."""
    w, h = 36, 28
    sheet = new(w * 3, h)
    for i, (rw, rh) in enumerate(((15, 16), (17, 11), (13, 20))):
        im = new(w, h)
        d = ImageDraw.Draw(im)
        top = h - 2 - rh
        d.rounded_rectangle((18 - rw, top, 17 + rw, h - 2), 4, fill=STRAW[1])
        d.rounded_rectangle((18 - rw, top, 17 + rw, top + 4), 3, fill=STRAW[0])
        d.rectangle((18 - rw + 2, h - 4, 17 + rw - 2, h - 2), fill=STRAW[2])
        rng = random.Random(9)
        for _ in range(26):
            x = rng.randint(18 - rw + 1, 17 + rw - 5)
            y = rng.randint(top + 3, h - 4)
            d.line((x, y, x + rng.randint(1, 4), y), fill=rng.choice((STRAW[0], STRAW[2], STRAW[2])))
        for x in (18 - rw // 2 - 1, 17 + rw // 2):  # cuerdas
            d.rectangle((x, top, x + 1, h - 2), fill=RED[1])
            d.point((x, top + 1), fill=RED[0])
        sheet.alpha_composite(outline(im), (i * w, 0))
    sheet.save(os.path.join(OUT, "hay.png"))


def windmill():
    """Torre del molino; el eje de las aspas queda en (32, 22)."""
    w, h = 64, 150
    im = new(w, h)
    d = ImageDraw.Draw(im)
    for y in range(28, h):  # cuerpo, más ancho abajo
        half = 13 + (y - 28) * 11 // (h - 28)
        d.line((32 - half, y, 31 + half, y), fill=WALL[0])
        d.line((32 - half, y, 32 - half + 3, y), fill=WALL[1])
        d.line((31 + half - half // 2, y, 31 + half, y), fill=WALL[1])
        d.line((31 + half - 3, y, 31 + half, y), fill=WALL[2])
    rng = random.Random(4)
    for _ in range(34):  # ladrillos sueltos
        y = rng.randrange(38, h - 4, 4)
        x = rng.randint(18, 42)
        d.line((x, y, x + 4, y), fill=WALL[2])
    for k in range(18):  # tejado rojo
        half = 2 + k
        d.line((32 - half, 10 + k, 31 + half, 10 + k), fill=RED[0] if k % 4 else RED[1])
        d.line((32 + half // 2, 10 + k, 31 + half, 10 + k), fill=RED[1] if k % 4 else RED[2])
    for y in (54, 92):  # ventanas
        d.rectangle((27, y, 36, y + 13), fill=WOOD[2])
        d.rectangle((29, y + 2, 34, y + 11), fill=(255, 214, 110, 255))
        d.line((29, y + 6, 34, y + 6), fill=WOOD[1])
    outline(im).save(os.path.join(OUT, "windmill.png"))

    # Aspa: del eje (0, 11) hacia la derecha, con la vela debajo.
    s = new(62, 22)
    d = ImageDraw.Draw(s)
    d.rectangle((14, 11, 54, 19), fill=CLOTH[0])
    for x in range(14, 55, 8):
        d.line((x, 11, x, 19), fill=CLOTH[1])
    d.rectangle((14, 17, 54, 19), fill=RED[0])
    d.rectangle((0, 9, 58, 11), fill=WOOD[1])
    d.line((0, 9, 58, 9), fill=WOOD[0])
    outline(s).save(os.path.join(OUT, "sail.png"))

    p = new(40, 12)  # tabla donde se pisa
    d = ImageDraw.Draw(p)
    d.rectangle((1, 1, 38, 6), fill=WOOD[1])
    d.rectangle((1, 1, 38, 2), fill=WOOD[0])
    for x in (10, 20, 29):
        d.line((x, 1, x, 6), fill=WOOD[2])
    d.rectangle((4, 7, 7, 9), fill=RED[1])
    d.rectangle((32, 7, 35, 9), fill=RED[1])
    outline(p).save(os.path.join(OUT, "plank.png"))

    a = new(12, 12)  # eje
    d = ImageDraw.Draw(a)
    d.ellipse((1, 1, 10, 10), fill=RED[0])
    d.ellipse((4, 4, 7, 7), fill=STRAW[0])
    outline(a).save(os.path.join(OUT, "axle.png"))


def messenger():
    """quieto, paso, paso y saludo, como las hojas de los aldeanos."""
    idle = Image.open(os.path.join(SPR, "sai descansando.png")).convert("RGBA")
    walk = Image.open(os.path.join(SPR, "sai caminando.png")).convert("RGBA")
    cells = [idle.crop((0, 0, 48, 32)), walk.crop((48, 0, 96, 32)), walk.crop((96, 0, 144, 32)), idle.crop((0, 0, 48, 32))]
    out = new(34 * 4, 27)
    for i, c in enumerate(cells):
        px = c.load()
        # Columna donde acaba la cara: de ahí a la derecha, abajo, es espada.
        face = max(x for x in range(48) for y in range(6, 16) if px[x, y][3] and px[x, y][0] > 220)
        for y in range(32):
            for x in range(48):
                r, g, b, a = px[x, y]
                if not a:
                    continue
                if x > face and y > 14:
                    px[x, y] = (0, 0, 0, 0)
                    continue
                h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
                if s > 0.35 and 0.5 < h < 0.72:  # azul de Sai -> rojo
                    h, s, v = 0.0, min(1.0, s * 0.92), v * 0.92
                elif s < 0.2 and 0.2 < v < 0.9:  # acero -> bronce rojizo
                    h, s, v = (0.09, 0.55, min(1, v * 1.25)) if y < 12 else (0.01, 0.62, min(1, v * 1.1))
                px[x, y] = tuple(round(k * 255) for k in colorsys.hsv_to_rgb(h, s, v)) + (a,)
        if i == 3:  # brazo en alto con la carta
            d = ImageDraw.Draw(c)
            fx = face + 1
            d.rectangle((fx, 12, fx + 1, 17), fill=(150, 60, 56, 255))
            d.rectangle((fx, 10, fx + 1, 11), fill=SKIN)
            d.rectangle((fx + 1, 5, fx + 5, 10), fill=CLOTH[0])
            d.point((fx + 3, 8), fill=RED[0])
            for x0, y0, x1, y1 in ((fx + 1, 4, fx + 5, 4), (fx + 1, 11, fx + 5, 11), (fx + 6, 5, fx + 6, 10)):
                d.line((x0, y0, x1, y1), fill=INK)
        box = c.getbbox()
        # Pies abajo del cuadro y cuerpo a la misma altura en todos.
        out.alpha_composite(c.crop((8, box[3] - 27, 42, box[3])), (i * 34, 0))
    out.save(os.path.join(SPR, "village", "villager_messenger.png"))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    tileset()
    hay()
    windmill()
    messenger()
