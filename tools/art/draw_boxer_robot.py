#!/usr/bin/env python3
"""Dibuja al robot peleador del pueblo (pixel art propio).

    python3 tools/art/draw_boxer_robot.py

Crea assets/sprites/enemies/boxer_robot.png, mirando a la derecha. Cuadros de
56x36: 0-3 camina, 4 prepara el puño, 5 primer puñetazo, 6 segundo, 7 golpeado,
8 roto.
"""
import os

from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "sprites", "enemies", "boxer_robot.png")
W, H = 56, 36
INK = (22, 18, 32, 255)
STEEL = [(214, 222, 236, 255), (150, 162, 188, 255), (98, 108, 140, 255), (62, 68, 98, 255)]
BLUE = [(120, 196, 236, 255), (56, 132, 196, 255), (34, 84, 146, 255), (26, 56, 104, 255)]
ORANGE = [(255, 190, 96, 255), (242, 134, 44, 255), (176, 80, 32, 255)]
RED = [(255, 120, 96, 255), (226, 44, 48, 255), (138, 22, 40, 255)]
GLOW = (255, 236, 190, 255)


def outline(im):
    src = im.copy().load()
    b = im.load()
    for y in range(H):
        for x in range(W):
            if not src[x, y][3] and any(
                    0 <= x + dx < W and 0 <= y + dy < H and src[x + dx, y + dy][3]
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                b[x, y] = INK
    return im


def leg(d, x, lift, far):
    y = 34 - lift
    d.rectangle((x + 1, 25, x + 3, y - 3), fill=STEEL[3 if far else 2])
    d.rectangle((x - 1, y - 3, x + 6, y), fill=BLUE[3 if far else 2])
    d.line((x - 1, y - 3, x + 5, y - 3), fill=BLUE[2 if far else 1])


def arm(d, sx, sy, fx, fy, far):
    """Brazo del hombro (sx, sy) al puño naranja (fx, fy)."""
    d.line((sx, sy, fx, fy), fill=STEEL[3 if far else 2], width=3)
    if not far:
        d.line((sx, sy - 1, fx, fy - 1), fill=STEEL[1])
    k = 1 if far else 0
    d.rounded_rectangle((fx - 3, fy - 4, fx + 5, fy + 4), 2, fill=ORANGE[1 + k])
    if not far:
        d.line((fx - 2, fy - 4, fx + 3, fy - 4), fill=ORANGE[0])
        for q in (-1, 2):
            d.line((fx + 5, fy + q, fx + 3, fy + q), fill=ORANGE[2])


def robot(feet, near, far, bob=0, lean=0, eye=1, off=False):
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    x, y = 18 + lean, bob
    leg(d, feet[1][0], feet[1][1], True)
    arm(d, x + 12, 18 + y, far[0], far[1] + y, True)
    leg(d, feet[0][0], feet[0][1], False)
    # Cuerpo azul con una luz en el pecho.
    d.rounded_rectangle((x, 14 + y, x + 14, 26 + y), 3, fill=BLUE[1])
    d.line((x + 2, 14 + y, x + 12, 14 + y), fill=BLUE[0])
    d.rectangle((x, 16 + y, x + 1, 24 + y), fill=BLUE[0])
    d.rectangle((x + 12, 16 + y, x + 14, 25 + y), fill=BLUE[2])
    d.rectangle((x, 24 + y, x + 14, 26 + y), fill=STEEL[2])
    d.rectangle((x + 7, 18 + y, x + 10, 21 + y), fill=INK if off else RED[eye])
    # Cabeza cuadrada con dos ojos y cresta naranja.
    d.rounded_rectangle((x + 1, 3 + y, x + 13, 12 + y), 2, fill=STEEL[1])
    d.line((x + 3, 3 + y, x + 11, 3 + y), fill=STEEL[0])
    d.rectangle((x + 4, 0 + y, x + 9, 2 + y), fill=ORANGE[1])
    d.rectangle((x + 5, 5 + y, x + 13, 8 + y), fill=INK)
    if not off:
        for ex in (7, 11):
            d.rectangle((x + ex, 6 + y, x + ex + 1, 7 + y), fill=RED[eye])
            d.point((x + ex + 1, 6 + y), fill=GLOW)
    d.rectangle((x + 6, 10 + y, x + 12, 10 + y), fill=STEEL[3])
    arm(d, x + 5, 18 + y, near[0], near[1] + y, False)
    return outline(im)


STAND = ((19, 0), (27, 0))
FRAMES = [
    robot(STAND, (32, 21), (37, 17)),
    robot(((15, 0), (30, 3)), (30, 22), (38, 18)),
    robot(((21, 0), (24, 0)), (32, 21), (37, 17), bob=1),
    robot(((28, 3), (17, 0)), (34, 20), (36, 18)),
    robot(((16, 0), (29, 0)), (11, 17), (36, 17), bob=1, lean=-2, eye=0),
    robot(((16, 0), (31, 0)), (47, 18), (28, 20), lean=3, eye=0),
    robot(((16, 0), (31, 0)), (20, 21), (47, 16), lean=3, eye=0),
    robot(STAND, (14, 12), (38, 10), lean=-3, eye=2),
    robot(((14, 0), (31, 0)), (14, 26), (40, 26), bob=5, eye=2, off=True),
]

if __name__ == "__main__":
    sheet = Image.new("RGBA", (W * len(FRAMES), H), (0, 0, 0, 0))
    for i, f in enumerate(FRAMES):
        sheet.paste(f, (i * W, 0))
    sheet.save(OUT)
