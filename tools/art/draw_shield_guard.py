#!/usr/bin/env python3
"""Dibuja al guardia con escudo (pixel art propio, hecho con este script).

    python3 tools/art/draw_shield_guard.py

Crea assets/sprites/enemies/shield_guard.png: el cuerpo sale del esqueleto y
el casco del caballero de assets/sprites/knight.png; el escudo se dibuja aquí.
Cuadros: 0-3 camina con el escudo bajado, 4 se da cuenta, 5-6 cubierto de
frente, 7 cubierto por arriba, 8 prepara el tajo, 9 tajo; 10-15 sin escudo:
camina, prepara el tajo y tajo.
"""
import os

from PIL import Image, ImageDraw

SPR = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "sprites")
W, H = 48, 40
OX, OY = 5, 10  # dónde cae el cuadro del esqueleto (37x30) dentro del nuestro
INK = (20, 12, 20, 255)
GOLD, GOLD_D = (250, 200, 80, 255), (190, 128, 40, 255)
RED, RED_L, RED_D = (190, 44, 52, 255), (232, 84, 76, 255), (130, 26, 44, 255)
BONE = (232, 222, 196, 255)

skeleton = Image.open(os.path.join(SPR, "enemies", "skeleton.png")).convert("RGBA")
helmet = Image.open(os.path.join(SPR, "knight.png")).convert("RGBA").crop((8, 8, 23, 21))


def body(i, sword=False):
    """Cuadro del esqueleto con casco; sin sword se borra la espada."""
    src = skeleton.crop((37 * i, 0, 37 * i + 37, 30))
    if not sword:
        ImageDraw.Draw(src).rectangle((22, 14, 36, 21), fill=(0, 0, 0, 0))
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    img.alpha_composite(src, (OX, OY))
    return img


def helm(img, i, dx=0, dy=0):
    """Centra el casco sobre la calavera de ese cuadro."""
    src = skeleton.crop((37 * i, 0, 37 * i + 37, 30))
    skull = [(x, y) for y in range(13) for x in range(37)
             if src.getpixel((x, y))[3] and min(src.getpixel((x, y))[:3]) > 130]
    left, top = min(p[0] for p in skull), min(p[1] for p in skull)
    img.alpha_composite(helmet, (OX + left - 2 + dx, OY + top - 5 + dy))
    return img


def shield_front(img, x, y, w=10, h=24):
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((x, y, x + w, y + h), 3, fill=GOLD, outline=INK)
    d.line((x + 1, y + h - 2, x + w - 1, y + h - 2), fill=GOLD_D)
    d.rectangle((x + 2, y + 3, x + w - 2, y + h - 3), fill=RED)
    d.line((x + 2, y + 3, x + 2, y + h - 3), fill=RED_L)
    d.line((x + w - 2, y + 3, x + w - 2, y + h - 3), fill=RED_D)
    cx, cy = x + w // 2, y + h // 2
    d.line((cx, cy - 6, cx, cy + 6), fill=GOLD)
    d.line((cx - 2, cy - 2, cx + 2, cy - 2), fill=GOLD)
    return img


def shield_flat(img, x, y, w=22, h=7):
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((x, y, x + w, y + h), 2, fill=GOLD, outline=INK)
    d.rectangle((x + 3, y + 2, x + w - 3, y + h - 2), fill=RED)
    d.line((x + 3, y + 2, x + w - 3, y + 2), fill=RED_L)
    d.rectangle((x + w // 2 - 1, y + 2, x + w // 2 + 1, y + h - 2), fill=GOLD_D)
    return img


def arm(img, x0, y0, x1, y1):
    d = ImageDraw.Draw(img)
    d.line((x0, y0, x1, y1), fill=INK, width=4)
    d.line((x0, y0, x1, y1), fill=BONE, width=2)
    return img


frames = [shield_flat(helm(body(i), i), 22, 29 + (i % 2), 17, 6) for i in range(4)]
frames.append(shield_front(helm(body(0), 0, 0, -1), 28, 21, 9, 17))
frames.append(shield_front(helm(body(0), 0), 28, 14))
frames.append(shield_front(helm(body(1), 1), 29, 14))
up = helm(body(0), 0, 0, 2)
arm(up, 29, 27, 31, 11)
frames.append(shield_flat(up, 10, 4, 25, 7))
frames.append(shield_front(helm(body(4, True), 4, 8), 28, 14))
frames.append(shield_flat(helm(body(5, True), 5), 14, 31, 14, 6))
frames += [helm(body(i), i) for i in range(4)]
frames.append(helm(body(4, True), 4, 8))
frames.append(helm(body(5, True), 5))

sheet = Image.new("RGBA", (W * len(frames), H), (0, 0, 0, 0))
for i, f in enumerate(frames):
    sheet.paste(f, (W * i, 0))
sheet.save(os.path.join(SPR, "enemies", "shield_guard.png"))
