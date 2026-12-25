#!/usr/bin/env python3
"""Dibuja al dron de la Pradera Dorada y su brazo (pixel art propio).

    python3 tools/art/draw_drone.py

Crea en assets/sprites/enemies/:
  drone.png       cuadros de 40x24: 0-1 vuela, 2-3 apunta (ojo encendido),
                  4 golpeado, 5 roto
  drone_claw.png  garra, 2 cuadros de 20x16: abierta y cerrada
  drone_link.png  eslabón del brazo
"""
import os

from PIL import Image, ImageDraw

import draw_robot as R
from draw_wheel_robot import outline

OUT = os.path.dirname(R.OUT)
INK, STEEL, RED, GLOW, YELLOW = R.INK, R.STEEL, R.RED, R.GLOW, R.YELLOW
W, H = 40, 24


def drone(spin=0, eye=1, broken=False):
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    tilt = 2 if broken else 0
    # Brazos de las hélices.
    d.line((6, 8, 14, 11), fill=STEEL[3], width=2)
    d.line((33, 8 + tilt, 25, 11), fill=STEEL[3], width=2)
    for k, x in enumerate((6, 33)):
        y = tilt * k
        d.rectangle((x - 1, 5 + y, x + 1, 9 + y), fill=STEEL[2])
    # Cuerpo: platillo de acero con franja de peligro.
    d.rounded_rectangle((11, 7, 28, 18), 5, fill=STEEL[1])
    d.line((15, 7, 24, 7), fill=STEEL[0])
    d.line((13, 8, 16, 8), fill=STEEL[0])
    d.rectangle((12, 15, 27, 16), fill=YELLOW)
    for x in range(13, 28, 4):
        d.line((x, 16, x + 1, 15), fill=INK)
    d.rectangle((16, 18, 23, 20), fill=STEEL[3])
    # Un ojo rojo en el centro.
    d.ellipse((15, 8, 24, 14), fill=INK)
    if broken:
        d.line((18, 9, 21, 12), fill=STEEL[2])
        d.line((21, 9, 18, 12), fill=STEEL[2])
    else:
        d.ellipse((17, 9, 22, 13), fill=RED[eye])
        d.point((20, 10), fill=GLOW)
    d.rectangle((19, 5, 20, 6), fill=RED[1])
    outline(im)
    # Hélices: aspas girando, sin borde para que parezcan rápidas.
    for k, x in enumerate((6, 33)):
        y = 4 + tilt * k
        if broken:
            d.line((x - 3, y + 1, x + 2, y - 1), fill=STEEL[1])
        elif spin == 0:
            d.line((x - 6, y, x + 6, y), fill=STEEL[0])
        else:
            d.line((x - 3, y, x + 3, y), fill=STEEL[1])
            d.line((x - 6, y, x - 4, y), fill=(*STEEL[1][:3], 110))
            d.line((x + 4, y, x + 6, y), fill=(*STEEL[1][:3], 110))
    return im


def claw(closed):
    im = Image.new("RGBA", (20, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((6, 1, 13, 5), 1, fill=RED[1])
    d.line((7, 1, 12, 1), fill=RED[0])
    s = 0 if closed else 2
    for pts in ([(6, 4), (4 - s, 8), (5 - s, 12), (8 - s, 13)], [(13, 4), (15 + s, 8), (14 + s, 12), (11 + s, 13)]):
        d.line(pts, fill=STEEL[1], width=2)
    d.point((4 - s, 8), fill=YELLOW)
    d.point((15 + s, 8), fill=YELLOW)
    return outline(im)


def link():
    im = Image.new("RGBA", (6, 7), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle((1, 1, 4, 5), fill=STEEL[2])
    d.line((1, 1, 1, 5), fill=STEEL[0])
    d.point((2, 3), fill=INK)
    d.point((3, 3), fill=INK)
    return outline(im)


FRAMES = [drone(0), drone(1), drone(0, eye=0), drone(1, eye=0), drone(0, eye=2), drone(broken=True)]

if __name__ == "__main__":
    sheet = Image.new("RGBA", (W * len(FRAMES), H), (0, 0, 0, 0))
    for i, f in enumerate(FRAMES):
        sheet.alpha_composite(f, (i * W, 0))
    sheet.save(os.path.join(OUT, "drone.png"))
    c = Image.new("RGBA", (40, 16), (0, 0, 0, 0))
    c.alpha_composite(claw(False), (0, 0))
    c.alpha_composite(claw(True), (20, 0))
    c.save(os.path.join(OUT, "drone_claw.png"))
    link().save(os.path.join(OUT, "drone_link.png"))
