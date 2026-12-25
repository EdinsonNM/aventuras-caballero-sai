#!/usr/bin/env python3
"""Dibuja al robot de una rueda de la Pradera Dorada (pixel art propio).

    python3 tools/art/draw_wheel_robot.py

Crea en assets/sprites/enemies/, mirando a la derecha:
  wheel_robot.png        cuadros de 32x40: 0-3 rueda, 4-5 toma impulso,
                         6 golpea, 7 golpeado, 8 roto
  wheel_robot_glove.png  puño
  wheel_robot_spring.png eslabón del brazo de resorte
Los brazos van aparte porque se estiran (scripts/enemies/wheel_robot.gd).
"""
import math
import os

from PIL import Image, ImageDraw

import draw_robot as R

OUT = os.path.dirname(R.OUT)
W, H = 32, 40
INK, STEEL, RED, GLOW, YELLOW = R.INK, R.STEEL, R.RED, R.GLOW, R.YELLOW


def outline(img):
    src = img.copy().load()
    b = img.load()
    w, h = img.size
    for y in range(h):
        for x in range(w):
            if not src[x, y][3] and any(
                    0 <= x + dx < w and 0 <= y + dy < h and src[x + dx, y + dy][3]
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                b[x, y] = INK
    return img


def wheel(d, cx, cy, turn):
    """Neumático con tacos, llanta de acero y tres radios que giran."""
    d.ellipse((cx - 8, cy - 8, cx + 8, cy + 8), fill=(52, 48, 68, 255))
    for k in range(8):
        a = turn + k * math.tau / 8
        x, y = cx + 7.2 * math.cos(a), cy + 7.2 * math.sin(a)
        d.rectangle((round(x), round(y), round(x) + 1, round(y) + 1), fill=(96, 90, 116, 255))
    d.ellipse((cx - 5, cy - 5, cx + 5, cy + 5), fill=STEEL[1])
    d.arc((cx - 5, cy - 5, cx + 5, cy + 5), 180, 290, fill=STEEL[0])
    for k in range(3):
        a = turn + k * math.tau / 3
        d.line((cx, cy, round(cx + 4 * math.cos(a)), round(cy + 4 * math.sin(a))), fill=STEEL[3])
    d.rectangle((cx - 1, cy - 1, cx + 1, cy + 1), fill=RED[1])


def robot(turn=0.0, lean=0, bob=0, eye=1, broken=False):
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    wheel(d, 15, 30, turn)
    # Horquilla que sujeta la rueda.
    d.rectangle((13, 21 + bob, 17, 25), fill=STEEL[3])
    d.line((13, 25, 13, 29), fill=STEEL[2])
    d.line((17, 25, 17, 29), fill=STEEL[2])
    x, y = lean, bob
    # Cuerpo: tambor rojo con franja de peligro.
    d.rounded_rectangle((8 + x, 12 + y, 22 + x, 22 + y), 3, fill=RED[1])
    d.line((10 + x, 12 + y, 20 + x, 12 + y), fill=RED[0])
    d.rectangle((20 + x, 14 + y, 22 + x, 20 + y), fill=RED[2])
    d.rectangle((8 + x, 18 + y, 22 + x, 20 + y), fill=YELLOW)
    for k in (9, 13, 17, 21):
        d.line((k + x, 20 + y, k + 1 + x, 18 + y), fill=INK)
    # Cabeza de cubo con un solo ojo grande.
    d.rounded_rectangle((8 + x, 3 + y, 22 + x, 11 + y), 2, fill=STEEL[1])
    d.line((10 + x, 3 + y, 20 + x, 3 + y), fill=STEEL[0])
    d.rectangle((8 + x, 5 + y, 9 + x, 9 + y), fill=STEEL[0])
    d.ellipse((13 + x, 4 + y, 20 + x, 10 + y), fill=INK)
    if broken:
        d.line((15 + x, 6 + y, 18 + x, 9 + y), fill=STEEL[2])
        d.line((18 + x, 6 + y, 15 + x, 9 + y), fill=STEEL[2])
    else:
        d.ellipse((15 + x, 5 + y, 19 + x, 9 + y), fill=RED[eye])
        d.point((18 + x, 6 + y), fill=GLOW)
    # Dos antenitas.
    for ax in (11, 18):
        d.line((ax + x, 1 + y, ax + x, 2 + y), fill=STEEL[3])
        d.point((ax + x, 0 + y if y >= 0 else 0), fill=YELLOW)
    return outline(im)


def glove():
    im = Image.new("RGBA", (16, 14), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle((1, 4, 3, 9), fill=YELLOW)
    d.rounded_rectangle((4, 2, 14, 11), 3, fill=STEEL[1])
    d.line((6, 2, 12, 2), fill=STEEL[0])
    d.line((5, 10, 12, 10), fill=STEEL[2])
    for y in (5, 8):
        d.line((10, y, 14, y), fill=STEEL[3])
    d.rectangle((6, 4, 8, 5), fill=STEEL[0])
    return outline(im)


def spring():
    im = Image.new("RGBA", (6, 8), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle((2, 1, 3, 6), fill=STEEL[1])
    d.point((2, 1), fill=STEEL[0])
    d.point((3, 6), fill=STEEL[3])
    return outline(im)


TURN = math.tau / 24
FRAMES = [
    robot(0), robot(TURN, bob=0), robot(TURN * 2, bob=1), robot(TURN * 3, bob=1),
    robot(0, lean=-2, eye=0), robot(TURN, lean=-3, bob=1, eye=0),
    robot(TURN * 2, lean=3, eye=0),
    robot(0, lean=-3, bob=1, eye=2),
    robot(0, lean=2, bob=4, broken=True),
]

if __name__ == "__main__":
    sheet = Image.new("RGBA", (W * len(FRAMES), H), (0, 0, 0, 0))
    for i, f in enumerate(FRAMES):
        sheet.alpha_composite(f, (i * W, 0))
    sheet.save(os.path.join(OUT, "wheel_robot.png"))
    glove().save(os.path.join(OUT, "wheel_robot_glove.png"))
    spring().save(os.path.join(OUT, "wheel_robot_spring.png"))
