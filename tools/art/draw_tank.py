#!/usr/bin/env python3
"""Dibuja el tanque del pueblo y al robot que lo maneja (pixel art propio).

    python3 tools/art/draw_tank.py

Crea assets/sprites/enemies/, mirando a la derecha:
  tank.png         96x40: 0-3 avanza, 4-5 apunta, 6 dispara, 7 averiado
  tank_driver.png  28x28: 0-1 maneja, 2 golpeado, 3 apagado
  tank_lid.png     tapa de la escotilla cerrada
"""
import math
import os

from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "sprites", "enemies")
INK = (22, 18, 32, 255)
STEEL = [(214, 222, 236, 255), (150, 162, 188, 255), (98, 108, 140, 255), (62, 68, 98, 255)]
HULL = [(150, 170, 120, 255), (104, 126, 86, 255), (72, 90, 68, 255), (48, 60, 54, 255)]
RED = [(255, 120, 96, 255), (226, 44, 48, 255), (138, 22, 40, 255)]
GLOW = (255, 236, 190, 255)
YELLOW = (250, 196, 62, 255)
TREAD = [(92, 84, 98, 255), (54, 48, 62, 255)]


def outline(im):
    src = im.copy().load()
    b = im.load()
    for y in range(im.height):
        for x in range(im.width):
            if not src[x, y][3] and any(
                    0 <= x + dx < im.width and 0 <= y + dy < im.height and src[x + dx, y + dy][3]
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                b[x, y] = INK
    return im


def tank(step=0, recoil=0, charge=0, broken=False):
    """El centro del tanque queda en x=40; el cañón sale por la derecha."""
    im = Image.new("RGBA", (96, 40), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Cañón, a la altura de Sai.
    x = 64 - recoil
    d.rectangle((x, 19, x + 20, 24), fill=STEEL[2])
    d.line((x, 19, x + 20, 19), fill=STEEL[0])
    d.rectangle((x + 17, 17, x + 22, 26), fill=RED[2])
    d.line((x + 17, 17, x + 22, 17), fill=RED[1])
    # Casco con chapas, remaches y franja de peligro.
    d.polygon(((12, 12), (58, 12), (69, 20), (69, 28), (9, 28), (9, 18)), fill=HULL[1])
    d.polygon(((14, 8), (54, 8), (58, 12), (12, 12)), fill=HULL[0])
    d.line((12, 13, 58, 13), fill=HULL[0])
    d.rectangle((9, 25, 69, 28), fill=HULL[2])
    d.rectangle((14, 21, 60, 24), fill=YELLOW)
    for k in range(14, 60, 6):
        d.line((k, 24, k + 3, 21), fill=INK)
    for k in (15, 26, 48, 57):
        d.point((k, 16), fill=HULL[3])
    # Calavera de robot pintada.
    d.rectangle((33, 14, 40, 19), fill=RED[1])
    d.rectangle((34, 16, 35, 17), fill=INK)
    d.rectangle((38, 16, 39, 17), fill=INK)
    # Escape.
    d.rectangle((6, 10, 9, 19), fill=STEEL[3])
    d.rectangle((5, 9, 10, 10), fill=STEEL[2])
    # Orugas: ruedas que giran y tacos que avanzan.
    d.rounded_rectangle((4, 26, 74, 38), 6, fill=TREAD[1])
    for k in range(-1, 12):
        tx = 7 + k * 6 + step * 6 // 4
        if 7 <= tx <= 69:
            d.rectangle((tx, 37, tx + 2, 38), fill=TREAD[0])
        bx = 7 + k * 6 - step * 6 // 4 + 6
        if 7 <= bx <= 69:
            d.rectangle((bx, 26, bx + 2, 26), fill=TREAD[0])
    for i in range(5):
        cx, cy = 13 + i * 13, 32
        d.ellipse((cx - 4, cy - 4, cx + 4, cy + 4), fill=STEEL[2])
        d.ellipse((cx - 3, cy - 4, cx + 2, cy + 1), fill=STEEL[1])
        a = step * math.pi / 8
        for q in range(2):
            dx, dy = math.cos(a + q * math.pi / 2) * 3, math.sin(a + q * math.pi / 2) * 3
            d.line((cx - dx, cy - dy, cx + dx, cy + dy), fill=STEEL[3])
    if broken:
        for a, b in (((18, 12), (24, 20)), ((24, 20), (21, 26)), ((50, 10), (46, 18)), ((46, 18), (52, 24))):
            d.line((a, b), fill=INK)
        d.rectangle((60, 15, 66, 20), fill=INK)
    outline(im)
    if charge:
        d.ellipse((89 - charge, 21 - charge, 89 + charge, 21 + charge), fill=RED[1])
        d.ellipse((88, 20, 90, 22), fill=GLOW)
    return im


def driver(bob=0, eye=1, off=False, hurt=False):
    """Robot asomado de cintura para arriba, con casco de tanquista."""
    im = Image.new("RGBA", (28, 28), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    y = bob
    d.rounded_rectangle((7, 16 + y, 20, 30), 3, fill=STEEL[1])
    d.rectangle((7, 18 + y, 8, 28), fill=STEEL[0])
    d.rectangle((7, 24 + y, 20, 26 + y), fill=YELLOW)
    for x in (9, 14, 19):
        d.line((x, 26 + y, x + 2, 24 + y), fill=INK)
    # Brazos a la palanca de mando (o en alto al recibir un golpe).
    if hurt:
        d.line((20, 18 + y, 24, 11 + y), fill=STEEL[2], width=3)
        d.line((7, 18 + y, 3, 11 + y), fill=STEEL[2], width=3)
    else:
        d.rectangle((18, 19 + y, 24, 21 + y), fill=STEEL[2])
        d.line((25, 16 + y, 25, 26), fill=INK)
        d.rectangle((24, 14 + y, 26, 16 + y), fill=RED[1])
    d.rounded_rectangle((6, 6 + y, 21, 15 + y), 3, fill=STEEL[1])
    d.rectangle((11, 9 + y, 21, 12 + y), fill=INK)
    if not off:
        d.rectangle((15, 9 + y, 20, 12 + y), fill=RED[eye])
        d.point((19, 10 + y), fill=GLOW)
    d.rounded_rectangle((5, 3 + y, 20, 8 + y), 3, fill=HULL[1])  # casco
    d.line((7, 3 + y, 18, 3 + y), fill=HULL[0])
    d.rectangle((5, 8 + y, 8, 13 + y), fill=HULL[2])
    d.rectangle((12, 4 + y, 14, 6 + y), fill=RED[1])
    return outline(im)


def save(name, frames):
    sheet = Image.new("RGBA", (frames[0].width * len(frames), frames[0].height), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        sheet.paste(f, (i * f.width, 0))
    sheet.save(os.path.join(OUT, name + ".png"))


if __name__ == "__main__":
    save("tank", [tank(k) for k in range(4)] + [tank(charge=2), tank(charge=4), tank(recoil=6), tank(broken=True)])
    save("tank_driver", [driver(), driver(1), driver(1, 0, hurt=True), driver(2, off=True, hurt=True)])
    lid = Image.new("RGBA", (28, 7), (0, 0, 0, 0))
    q = ImageDraw.Draw(lid)
    q.rounded_rectangle((2, 1, 25, 7), 2, fill=STEEL[2])
    q.line((4, 1, 23, 1), fill=STEEL[0])
    q.rectangle((12, 2, 15, 3), fill=RED[1])
    outline(lid).save(os.path.join(OUT, "tank_lid.png"))
