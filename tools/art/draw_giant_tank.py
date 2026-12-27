#!/usr/bin/env python3
"""Dibuja el Tanque Gigante, jefe del pueblo (pixel art propio).

    python3 tools/art/draw_giant_tank.py

Crea assets/sprites/boss/giant_tank/, mirando a la derecha:
  tank.png    casco, 184x136, 4 cuadros de orugas por 3 filas de daño; el
              centro queda en x=92 y el suelo en la última fila
  turret.png  cabina del piloto, encima del casco: 0 sana, 1 dañada
  wheel.png, segment.png  rueda que se estira y su brazo
  pipe.png    tramo del cañón estirado
  platform_low.png, platform_high.png  andamios de la arena
  cannon.png  58x30: cañón de la boca, con 0-2 de carga
  eyes.png    26x14: 0 normal, 1 furioso, 2 apagado
  bomb.png    18x20: 0 apagada, 1 a punto de estallar
"""
import math
import os

from PIL import Image, ImageDraw

from draw_tank import GLOW, HULL, INK, RED, STEEL, TREAD, YELLOW, outline

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "sprites", "boss", "giant_tank")
W, H = 184, 136
FLAME = [(255, 238, 150, 255), (255, 166, 56, 255), (222, 74, 36, 255)]


def wheel(d, cx, cy, r, angle):
    d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=STEEL[3])
    d.ellipse((cx - r + 1, cy - r + 1, cx + r - 2, cy + r - 2), fill=STEEL[2])
    d.ellipse((cx - r + 3, cy - r + 3, cx + r - 4, cy + r - 4), fill=STEEL[1])
    for q in range(3):
        a = angle + q * math.pi / 3
        dx, dy = math.cos(a) * (r - 3), math.sin(a) * (r - 3)
        d.line((cx - dx, cy - dy, cx + dx, cy + dy), fill=STEEL[3], width=2)
    d.ellipse((cx - 3, cy - 3, cx + 3, cy + 3), fill=RED[2])
    d.point((cx - 1, cy - 1), fill=RED[0])


def rivets(d, xs, y, color):
    for x in xs:
        d.rectangle((x, y, x + 1, y + 1), fill=color)


def turret(hurt):
    """La cabina del piloto: es lo que sale volando."""
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Bandera roja de su reino, en un mástil.
    d.line((44, 2, 44, 34), fill=STEEL[2], width=2)
    d.polygon(((42, 3), (24, 7), (29, 12), (23, 18), (42, 21)), fill=RED[1])
    d.line((41, 4, 26, 7), fill=RED[0])
    d.ellipse((31, 9, 36, 14), fill=YELLOW)
    # Tubos de las bombas, en lo alto de la torreta.
    for x in (84, 100):
        d.polygon(((x, 34), (x + 14, 10), (x + 24, 16), (x + 12, 38)), fill=STEEL[2])
        d.line((x + 1, 33, x + 14, 11), fill=STEEL[0])
        d.polygon(((x + 12, 9), (x + 15, 5), (x + 28, 13), (x + 25, 18)), fill=RED[2])
        d.line((x + 15, 6, x + 27, 13), fill=RED[1])
    # Torreta.
    d.polygon(((36, 36), (46, 28), (110, 28), (122, 40), (128, 62), (32, 62)), fill=HULL[1])
    d.line((46, 28, 110, 28), fill=HULL[0], width=2)
    d.polygon(((32, 62), (34, 50), (125, 50), (128, 62)), fill=HULL[2])
    rivets(d, range(42, 122, 13), 53, HULL[3])
    d.rectangle((48, 33, 76, 46), fill=HULL[2])  # emblema: calavera de robot
    d.rounded_rectangle((54, 33, 69, 43), 2, fill=STEEL[0])
    d.rectangle((57, 37, 60, 40), fill=INK)
    d.rectangle((64, 37, 67, 40), fill=INK)
    for x in (57, 61, 65):
        d.rectangle((x, 43, x + 1, 46), fill=STEEL[1])
    if hurt:
        d.line(((112, 28), (106, 36), (112, 44)), fill=INK, width=2)
        d.polygon(((86, 40), (98, 36), (104, 46), (94, 54), (84, 49)), fill=INK)
        d.ellipse((89, 41, 99, 50), fill=FLAME[1])
        d.ellipse((92, 44, 96, 48), fill=FLAME[0])
    return outline(im)


def hull(step, hurt):
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Escapes.
    for x in (8, 17):
        d.rectangle((x, 62, x + 5, 74), fill=STEEL[3])
        d.rectangle((x - 1, 60, x + 6, 63), fill=STEEL[2])
    # El hueco de la cabina: se ve cuando ya no está.
    d.ellipse((36, 58, 124, 72), fill=INK)
    d.ellipse((46, 60, 114, 70), fill=FLAME[2])
    d.ellipse((60, 61, 100, 68), fill=FLAME[1])
    # Casco.
    d.polygon(((8, 64), (138, 60), (166, 74), (168, 106), (6, 106)), fill=HULL[1])
    d.line((8, 64, 138, 60), fill=HULL[0], width=2)
    d.polygon(((6, 92), (168, 92), (168, 106), (6, 106)), fill=HULL[2])
    d.rectangle((10, 82, 126, 89), fill=YELLOW)
    for x in range(10, 122, 12):
        d.polygon(((x, 89), (x + 6, 82), (x + 11, 82), (x + 5, 89)), fill=INK)
    rivets(d, range(14, 124, 15), 73, HULL[3])
    for x in (44, 88):
        d.line((x, 66, x, 81), fill=HULL[3])
    # Cara de acero, con cejas; los ojos y el cañón van aparte.
    d.polygon(((126, 58), (158, 58), (174, 72), (176, 104), (166, 114), (132, 114), (126, 104)), fill=STEEL[1])
    d.line((127, 58, 158, 58), fill=STEEL[0], width=2)
    d.line((158, 58, 174, 72), fill=STEEL[0])
    d.polygon(((126, 96), (176, 96), (176, 104), (166, 114), (132, 114), (126, 104)), fill=STEEL[2])
    d.rectangle((136, 70, 164, 85), fill=INK)
    d.polygon(((132, 64), (152, 72), (170, 66), (170, 70), (152, 77), (132, 69)), fill=STEEL[3])
    for x in range(136, 172, 7):  # dientes sobre el cañón
        d.polygon(((x, 96), (x + 5, 96), (x + 2, 101)), fill=STEEL[0])
    # Orugas.
    d.rounded_rectangle((4, 98, 164, 135), 17, fill=TREAD[1])
    d.rounded_rectangle((8, 102, 160, 131), 13, fill=(34, 30, 42, 255))
    for k in range(-1, 17):
        x = 14 + k * 10 + step * 10 // 4
        if 14 <= x <= 150:
            d.rectangle((x, 132, x + 5, 135), fill=TREAD[0])
        x = 24 + k * 10 - step * 10 // 4
        if 14 <= x <= 150:
            d.rectangle((x, 98, x + 5, 100), fill=TREAD[0])
    for i in range(5):
        wheel(d, 23 + i * 30, 117, 13, step * math.pi / 12)
    # Daños: grietas, chapas rotas y fuego dentro.
    if hurt:
        for pts in (((40, 64), (48, 70), (44, 76), (52, 82)), ((160, 60), (154, 66), (160, 72))):
            d.line(pts, fill=INK, width=2)
        d.polygon(((68, 64), (80, 63), (84, 70), (74, 76), (66, 71)), fill=INK)
        d.ellipse((71, 66, 79, 72), fill=FLAME[2])
    if hurt > 1:
        d.ellipse((72, 67, 78, 71), fill=FLAME[1])
        for pts in (((18, 64), (26, 74), (20, 80)), ((128, 90), (136, 98), (132, 108)), ((120, 62), (114, 70), (120, 78))):
            d.line(pts, fill=INK, width=2)
    return outline(im)


def cannon(charge):
    im = Image.new("RGBA", (58, 30), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle((1, 5, 40, 24), fill=STEEL[2])
    d.rectangle((1, 5, 40, 8), fill=STEEL[0])
    d.rectangle((1, 20, 40, 24), fill=STEEL[3])
    for x in (10, 22):
        d.rectangle((x, 4, x + 4, 25), fill=STEEL[3])
        d.line((x, 5, x, 24), fill=STEEL[1])
    d.rectangle((38, 1, 50, 28), fill=RED[1])
    d.rectangle((38, 1, 50, 4), fill=RED[0])
    d.rectangle((38, 23, 50, 28), fill=RED[2])
    d.rectangle((48, 6, 50, 23), fill=INK)
    outline(im)
    if charge:
        r = 3 + charge * 2
        d.ellipse((50 - r, 14 - r, 50 + r, 14 + r), fill=FLAME[1])
        d.ellipse((51 - charge, 14 - charge, 51 + charge, 14 + charge), fill=GLOW)
    return im


def eyes(kind):
    im = Image.new("RGBA", (26, 14), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for x in (2, 15):
        if kind == 2:
            d.line((x + 1, 4, x + 7, 10), fill=RED[2], width=2)
            d.line((x + 7, 4, x + 1, 10), fill=RED[2], width=2)
            continue
        d.rectangle((x, 3, x + 8, 11), fill=RED[1])
        d.rectangle((x + 2, 5, x + 6, 9), fill=RED[0] if kind == 0 else FLAME[0])
        d.rectangle((x + 4, 6, x + 6, 8), fill=GLOW)
    return im


def bomb(hot):
    im = Image.new("RGBA", (18, 20), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse((2, 5, 15, 18), fill=RED[1] if hot else (58, 54, 72, 255))
    d.ellipse((4, 7, 8, 11), fill=RED[0] if hot else STEEL[2])
    d.rectangle((2, 11, 15, 13), fill=YELLOW)
    d.rectangle((7, 3, 10, 5), fill=STEEL[1])
    outline(im)
    d.rectangle((10, 0, 12, 2), fill=FLAME[0] if hot else FLAME[1])
    return im


def wheel_part():
    im = Image.new("RGBA", (34, 34), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for k in range(10):  # tacos
        x, y = 16.5 + math.cos(k * math.pi / 5) * 14, 16.5 + math.sin(k * math.pi / 5) * 14
        d.rectangle((x - 2, y - 2, x + 2, y + 2), fill=TREAD[0])
    d.ellipse((3, 3, 30, 30), fill=TREAD[1])
    wheel(d, 17, 17, 11, 0.3)
    return outline(im)


def segment():
    im = Image.new("RGBA", (10, 10), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle((1, 1, 8, 8), fill=STEEL[2])
    d.line((1, 1, 8, 1), fill=STEEL[0])
    d.rectangle((3, 4, 6, 6), fill=STEEL[3])
    return outline(im)


def pipe():
    """Tramo del cañón estirado, para repetir."""
    im = Image.new("RGBA", (16, 18), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle((0, 0, 15, 17), fill=INK)
    d.rectangle((0, 1, 15, 16), fill=STEEL[2])
    d.rectangle((0, 1, 15, 4), fill=STEEL[1])
    d.rectangle((0, 13, 15, 16), fill=STEEL[3])
    d.rectangle((0, 0, 2, 17), fill=STEEL[3])
    return im


def platform(width, chains):
    """Andamio de madera; con cadenas cuelga y si no se apoya en postes."""
    im = Image.new("RGBA", (width, 60 if not chains else 150), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    top = im.height - 12 if chains else 1
    wood = [(206, 150, 92, 255), (160, 106, 64, 255), (112, 70, 48, 255)]
    if chains:
        for x in (8, width - 10):
            for y in range(0, top, 6):
                d.rectangle((x, y, x + 2, y + 4), fill=STEEL[1] if y % 12 else STEEL[2])
    else:
        for x in (6, width - 11):
            d.rectangle((x, top + 8, x + 4, 59), fill=wood[2])
        d.line((9, 58, width - 9, top + 12), fill=wood[2], width=2)
        d.line((9, top + 12, width - 9, 58), fill=wood[2], width=2)
    d.rectangle((1, top, width - 2, top + 8), fill=wood[1])
    d.rectangle((1, top, width - 2, top + 2), fill=wood[0])
    for x in range(12, width - 2, 14):
        d.line((x, top + 1, x, top + 8), fill=wood[2])
    for x in (3, width - 5):
        d.rectangle((x, top + 4, x + 1, top + 5), fill=STEEL[0])
    return outline(im)


def sheet(name, rows):
    w, h = rows[0][0].size
    s = Image.new("RGBA", (w * len(rows[0]), h * len(rows)), (0, 0, 0, 0))
    for y, row in enumerate(rows):
        for x, f in enumerate(row):
            s.paste(f, (x * w, y * h))
    s.save(os.path.join(OUT, name + ".png"))


if __name__ == "__main__":
    sheet("tank", [[hull(k, hurt) for k in range(4)] for hurt in range(3)])
    sheet("turret", [[turret(0), turret(1)]])
    sheet("wheel", [[wheel_part()]])
    sheet("segment", [[segment()]])
    sheet("pipe", [[pipe()]])
    sheet("platform_low", [[platform(56, False)]])
    sheet("platform_high", [[platform(72, True)]])
    sheet("cannon", [[cannon(k) for k in range(3)]])
    sheet("eyes", [[eyes(k) for k in range(3)]])
    sheet("bomb", [[bomb(0), bomb(1)]])
