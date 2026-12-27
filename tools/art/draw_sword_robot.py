#!/usr/bin/env python3
"""Dibuja al robot espadachín del pueblo (pixel art propio).

    python3 tools/art/draw_sword_robot.py

Crea assets/sprites/enemies/sword_robot.png, mirando a la derecha. Cuadros de
64x40: 0-3 camina, 4 levanta la espada, 5 tajo, 6 golpeado, 7 roto.
"""
import os

from PIL import Image, ImageDraw

from draw_boxer_robot import GLOW, INK, RED, STEEL

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "sprites", "enemies", "sword_robot.png")
W, H = 64, 40
GREEN = [(156, 220, 132, 255), (74, 158, 92, 255), (42, 106, 76, 255), (30, 70, 62, 255)]
GOLD = (246, 198, 72, 255)
BLADE = [(255, 246, 214, 255), (255, 150, 84, 255), (226, 60, 48, 255)]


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
    y = 38 - lift
    d.rectangle((x, 30, x + 2, y - 2), fill=STEEL[3 if far else 2])
    d.rectangle((x - 1, y - 2, x + 4, y), fill=GREEN[3 if far else 2])


def sword(d, hand, tip):
    """Espada encendida de la mano a la punta."""
    (hx, hy), (tx, ty) = hand, tip
    d.line((hx, hy, tx, ty), fill=BLADE[2], width=4)
    d.line((hx, hy, tx, ty), fill=BLADE[1], width=2)
    d.line((hx, hy, tx, ty), fill=BLADE[0])
    d.rectangle((hx - 2, hy - 2, hx + 2, hy + 2), fill=GOLD)


def robot(feet, hand, tip, bob=0, lean=0, eye=1, off=False, arc=False):
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    x, y = 25 + lean, bob
    leg(d, feet[1][0], feet[1][1], True)
    # Brazo de atrás, con un escudito redondo de adorno en el hombro.
    d.line((x + 9, 22 + y, x + 12, 27 + y), fill=STEEL[3], width=3)
    leg(d, feet[0][0], feet[0][1], False)
    # Cuerpo delgado con peto verde.
    d.polygon([(x, 19 + y), (x + 10, 19 + y), (x + 9, 30 + y), (x + 2, 30 + y)], fill=GREEN[1])
    d.line((x + 1, 19 + y, x + 9, 19 + y), fill=GREEN[0])
    d.line((x + 9, 21 + y, x + 8, 30 + y), fill=GREEN[2])
    d.rectangle((x + 2, 28 + y, x + 9, 30 + y), fill=STEEL[2])
    d.rectangle((x + 5, 22 + y, x + 7, 24 + y), fill=STEEL[3] if off else GOLD)
    # Casco con visera de una sola luz y antena.
    d.rounded_rectangle((x, 9 + y, x + 11, 17 + y), 3, fill=STEEL[1])
    d.line((x + 3, 9 + y, x + 9, 9 + y), fill=STEEL[0])
    d.rectangle((x + 3, 12 + y, x + 11, 14 + y), fill=INK)
    if not off:
        d.rectangle((x + 6, 13 + y, x + 10, 13 + y), fill=RED[eye])
        d.point((x + 10, 13 + y), fill=GLOW)
    d.line((x + 2, 9 + y, x - 1, 4 + y), fill=GREEN[2])
    d.rectangle((x - 2, 3 + y, x - 1, 4 + y), fill=RED[1])
    if arc:
        # Estela del tajo, de arriba hacia delante.
        d.arc((x - 4, 6, x + 34, 46), 265, 350, fill=BLADE[2], width=4)
        d.arc((x - 3, 7, x + 33, 45), 275, 350, fill=BLADE[1], width=2)
    hand, tip = (hand[0], hand[1] + y), (tip[0], tip[1] + y)
    if not off:
        sword(d, hand, tip)
    d.line((x + 2, 22 + y, *hand), fill=STEEL[2], width=3)
    d.rectangle((x, 19 + y, x + 4, 23 + y), fill=GREEN[0])
    d.rectangle((hand[0] - 2, hand[1] - 1, hand[0] + 1, hand[1] + 2), fill=STEEL[0])
    return outline(im)


FRAMES = [
    robot(((27, 0), (32, 0)), (36, 28), (47, 19)),
    robot(((23, 0), (36, 3)), (35, 28), (46, 19)),
    robot(((28, 0), (30, 0)), (36, 28), (47, 19), bob=1),
    robot(((34, 3), (24, 0)), (37, 28), (48, 19)),
    robot(((24, 0), (35, 0)), (21, 15), (9, 7), bob=1, lean=-2, eye=0),
    robot(((28, 0), (37, 0)), (42, 27), (59, 30), lean=4, eye=0, arc=True),
    robot(((27, 0), (33, 0)), (18, 27), (8, 34), lean=-3, eye=2),
    robot(((22, 0), (36, 0)), (22, 31), (22, 31), bob=5, off=True),
]

if __name__ == "__main__":
    sheet = Image.new("RGBA", (W * len(FRAMES), H), (0, 0, 0, 0))
    for i, f in enumerate(FRAMES):
        sheet.paste(f, (i * W, 0))
    sheet.save(OUT)
