#!/usr/bin/env python3
"""Dibuja al robot de la Pradera Dorada (pixel art propio).

    python3 tools/art/draw_robot.py

Crea assets/sprites/enemies/robot.png, mirando a la derecha. Cuadros de 40x32:
0-3 camina, 4-5 carga el disparo, 6 dispara, 7 golpeado, 8 roto.
"""
import os

from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "sprites", "enemies", "robot.png")
W, H, N = 40, 32, 9
INK = (22, 18, 32, 255)
STEEL = [(214, 222, 236, 255), (150, 162, 188, 255), (98, 108, 140, 255), (62, 68, 98, 255)]
RED = [(255, 120, 96, 255), (226, 44, 48, 255), (138, 22, 40, 255)]
GLOW = (255, 236, 190, 255)
YELLOW = (250, 196, 62, 255)


def outline(img):
    src = img.copy().load()
    b = img.load()
    for y in range(H):
        for x in range(W):
            if src[x, y][3]:
                continue
            if any(0 <= x + dx < W and 0 <= y + dy < H and src[x + dx, y + dy][3]
                   for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                b[x, y] = INK
    return img


def foot(d, x, lift, shade):
    y = 30 - lift
    d.rectangle((x, 24, x + 2, y - 3), fill=STEEL[3])
    d.rectangle((x - 1, y - 2, x + 5, y), fill=STEEL[shade])
    d.line((x - 1, y - 2, x + 5, y - 2), fill=STEEL[shade - 1])


def robot(feet=((13, 0), (20, 0)), bob=0, charge=0, recoil=0, eye=1, broken=False):
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    foot(d, feet[1][0], feet[1][1], 3)
    foot(d, feet[0][0], feet[0][1], 2)
    y = bob
    # Cuerpo: barril de acero con franja amarilla de peligro.
    d.rounded_rectangle((10, 14 + y, 25, 25 + y), 3, fill=STEEL[1])
    d.line((12, 14 + y, 23, 14 + y), fill=STEEL[0])
    d.rectangle((10, 16 + y, 11, 23 + y), fill=STEEL[0])
    d.rectangle((23, 16 + y, 25, 23 + y), fill=STEEL[2])
    d.rectangle((10, 21 + y, 25, 23 + y), fill=YELLOW)
    for x in (12, 16, 20, 24):
        d.line((x, 23 + y, x + 2, 21 + y), fill=INK)
    # Cabeza con visor rojo y antena.
    d.rounded_rectangle((11, 5 + y, 24, 13 + y), 3, fill=STEEL[1])
    d.line((13, 5 + y, 22, 5 + y), fill=STEEL[0])
    d.rectangle((15, 8 + y, 24, 10 + y), fill=INK)
    if not broken:
        d.rectangle((19, 8 + y, 23, 10 + y), fill=RED[eye])
        d.point((22, 9 + y), fill=GLOW)
    d.line((14, 1 + y, 14, 4 + y), fill=STEEL[3])
    d.rectangle((13, 0 + y, 15, 1 + y), fill=RED[2 if broken else eye])
    # Brazo cañón a la altura del pecho.
    ax = 18 - recoil
    d.rectangle((ax, 15 + y, ax + 13, 19 + y), fill=STEEL[2])
    d.line((ax, 15 + y, ax + 13, 15 + y), fill=STEEL[0])
    d.rectangle((ax + 11, 14 + y, ax + 14, 20 + y), fill=RED[2])
    d.line((ax + 11, 14 + y, ax + 14, 14 + y), fill=RED[1])
    d.ellipse((ax - 2, 14 + y, ax + 4, 20 + y), fill=STEEL[1])
    outline(im)
    if charge:
        cx, cy = ax + 17, 17 + y
        d.ellipse((cx - charge, cy - charge, cx + charge, cy + charge), fill=RED[1])
        d.point((cx, cy), fill=GLOW)
    return im


FRAMES = [
    robot(((13, 0), (20, 0))),
    robot(((10, 0), (22, 2)), bob=-1 + 1),
    robot(((15, 0), (18, 0)), bob=1),
    robot(((18, 2), (13, 0))),
    robot(charge=1, eye=0),
    robot(charge=2, eye=0, bob=1),
    robot(recoil=4, eye=0),
    robot(((11, 0), (22, 0)), bob=1, eye=2),
    robot(((9, 0), (23, 0)), bob=4, recoil=2, broken=True),
]

if __name__ == "__main__":
    sheet = Image.new("RGBA", (W * N, H), (0, 0, 0, 0))
    for i, f in enumerate(FRAMES):
        sheet.alpha_composite(f, (i * W, 0))
    sheet.save(OUT)
