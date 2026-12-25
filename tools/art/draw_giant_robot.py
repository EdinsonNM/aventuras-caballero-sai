#!/usr/bin/env python3
"""Dibuja por piezas al Robot Gigante, jefe del nivel 5 (pixel art propio).

    python3 tools/art/draw_giant_robot.py

Crea en assets/sprites/boss/giant_robot/:
  torso.png    pecho, hombros y cintura (el reactor va aparte)
  core.png     reactor, 3 cuadros de 44x44: cerrado, abierto, sobrecalentado
  head.png     casco, 3 cuadros de 88x72: apagado, ojo encendido, ojo cargando
  jaw.png      mandíbula
  fist.png     puño, 2 cuadros de 52x48: normal y golpeado
  segment.png  anillo del brazo y del cuello
  missile.png  misil, con la punta hacia abajo
La luz viene de arriba a la izquierda, como en el robot pequeño.
"""
import os

import numpy as np
from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "sprites", "boss", "giant_robot")
INK = (22, 18, 32)
# De claro a oscuro.
STEEL = [(226, 234, 246), (178, 190, 214), (134, 146, 176), (98, 108, 140), (66, 72, 102), (44, 46, 72)]
DARK = [(112, 116, 144), (82, 86, 114), (60, 62, 90), (46, 46, 70), (36, 34, 54), (28, 24, 40)]
RED = [(255, 150, 116), (240, 84, 70), (206, 42, 50), (160, 28, 44), (112, 20, 40), (74, 14, 34)]
GOLD = [(255, 238, 150), (250, 204, 74), (222, 158, 44), (176, 112, 36), (124, 74, 34), (84, 48, 30)]


class Art:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.px = np.zeros((h, w, 4), np.uint8)

    def mask(self, kind, pts, radius=0):
        im = Image.new("1", (self.w, self.h))
        d = ImageDraw.Draw(im)
        if kind == "poly":
            d.polygon(pts, fill=1)
        elif kind == "oval":
            d.ellipse(pts, fill=1)
        else:
            d.rounded_rectangle(pts, radius, fill=1)
        return np.array(im)

    def plate(self, m, ramp, bevel=2, lift=0.0, round_=False):
        """Placa con borde de tinta, bisel claro arriba y sombra abajo."""
        ys, xs = np.nonzero(m)
        x0, x1, y0, y1 = xs.min(), xs.max(), ys.min(), ys.max()
        yy, xx = np.mgrid[0:self.h, 0:self.w]
        u = (xx - x0) / max(x1 - x0, 1)
        v = (yy - y0) / max(y1 - y0, 1)
        if round_:
            tone = 1.0 + 4.2 * np.hypot(u - 0.32, v - 0.28)
        else:
            tone = 1.3 + 0.9 * u + 1.7 * v
        tone = tone - lift + np.where((xx + yy) % 2 == 0, 0.18, -0.18)
        for k in range(1, bevel + 1):
            lit = m & ~(shift(m, 0, k) & shift(m, k, 0))
            shade = m & ~(shift(m, 0, -k) & shift(m, -k, 0))
            tone = np.where(lit, tone - 1.0, tone)
            tone = np.where(shade & ~lit, tone + 0.8, tone)
        idx = np.clip(np.rint(tone), 0, 5).astype(int)
        cols = np.array(ramp, np.uint8)[idx]
        edge = grow(m) & ~m
        self.px[edge] = (*INK, 255)
        self.px[m, :3] = cols[m]
        self.px[m, 3] = 255

    def poly(self, pts, ramp, **k):
        self.plate(self.mask("poly", pts), ramp, **k)

    def box(self, x0, y0, x1, y1, ramp, r=0, **k):
        self.plate(self.mask("box", (x0, y0, x1, y1), r), ramp, **k)

    def oval(self, x0, y0, x1, y1, ramp, **k):
        self.plate(self.mask("oval", (x0, y0, x1, y1)), ramp, round_=True, **k)

    def fill(self, x0, y0, x1, y1, c):
        self.px[y0:y1 + 1, x0:x1 + 1] = (*c, 255)

    def rivet(self, *pts):
        for x, y in pts:
            self.fill(x, y, x + 1, y + 1, STEEL[4])
            self.fill(x, y, x, y, STEEL[0])

    def stripes(self, x0, y0, x1, y1, step=8):
        """Franja amarilla y negra de peligro."""
        self.box(x0, y0, x1, y1, GOLD, bevel=1)
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                if (x + y) % (step * 2) < step:
                    self.px[y, x, :3] = DARK[4] if y > y0 else DARK[2]

    def vents(self, x0, y0, x1, n, gap=4):
        for k in range(n):
            y = y0 + k * gap
            self.fill(x0, y, x1, y + 1, INK)
            self.fill(x0, y + 2, x1, y + 2, STEEL[1])

    def image(self):
        return Image.fromarray(self.px, "RGBA")


def shift(m, dx, dy):
    """m desplazada; fuera del dibujo cuenta como vacío."""
    r = np.zeros_like(m)
    h, w = m.shape
    r[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = \
        m[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return r


def grow(m):
    return m | shift(m, 1, 0) | shift(m, -1, 0) | shift(m, 0, 1) | shift(m, 0, -1)


def mirror(pts, w):
    return [(w - 1 - x, y) for x, y in pts]


def torso():
    w = 176
    a = Art(w, 150)
    # Chimeneas detrás de los hombros.
    for x in (30, 134):
        a.box(x, 2, x + 12, 40, DARK, bevel=2)
        a.box(x - 2, 2, x + 14, 8, STEEL, bevel=1)
        a.fill(x + 1, 3, x + 11, 4, INK)
    # Cuello y cintura.
    a.box(70, 8, 105, 34, DARK, bevel=1)
    a.vents(74, 12, 101, 4)
    a.box(58, 100, 117, 149, DARK, r=3)
    for y in (108, 118, 128, 138):
        a.box(54, y, 121, y + 6, STEEL, r=3, bevel=1, lift=-0.8)
    # Tubos rojos de los costados.
    for s in (0, 1):
        for k, (x, y) in enumerate([(46, 92), (43, 99), (43, 107), (46, 115), (51, 122)]):
            x = x if s == 0 else w - 1 - x - 9
            a.oval(x, y, x + 9, y + 9, RED, bevel=1)
    # Pecho: dos placas grandes que dejan el hueco del reactor.
    chest = [(34, 26), (72, 22), (87, 30), (87, 104), (62, 104), (42, 84), (32, 52)]
    a.poly(chest, STEEL, bevel=3)
    a.poly(mirror(chest, w), STEEL, bevel=3, lift=-0.7)
    inner = [(44, 36), (70, 32), (78, 38), (78, 46), (48, 52)]
    a.poly(inner, STEEL, bevel=1, lift=0.8)
    a.poly(mirror(inner, w), STEEL, bevel=1, lift=0.1)
    a.box(83, 26, 92, 48, RED, bevel=1)
    a.rivet((86, 30), (88, 42), (38, 58), (136, 58), (48, 82), (126, 82), (60, 98), (114, 98))
    a.vents(46, 62, 58, 4)
    a.vents(117, 62, 129, 4)
    # Hueco del reactor.
    a.oval(62, 50, 113, 101, DARK, bevel=2)
    # Hombreras redondas con franja de peligro.
    for x, lift in ((2, 0.4), (126, -0.5)):
        a.oval(x, 18, x + 47, 65, STEEL, bevel=2, lift=lift)
        a.oval(x + 11, 27, x + 36, 52, RED, bevel=2)
        a.oval(x + 19, 35, x + 28, 44, GOLD, bevel=1)
        a.stripes(x + 7, 57, x + 40, 63, 5)
        a.rivet((x + 6, 34), (x + 40, 34), (x + 23, 21))
    return a.image()


def core():
    sheet = Image.new("RGBA", (132, 44))
    for i in range(3):
        a = Art(44, 44)
        a.oval(1, 1, 42, 42, GOLD if i else STEEL, bevel=2)
        a.oval(6, 6, 37, 37, DARK, bevel=1)
        if i == 0:
            # Persiana cerrada: solo se ve una rendija roja.
            a.oval(8, 8, 35, 35, STEEL, bevel=1, lift=-0.5)
            for y in (13, 18, 24, 29):
                a.fill(11, y, 32, y, INK)
            a.fill(12, 21, 31, 22, RED[2])
            a.fill(16, 21, 27, 21, RED[0])
        else:
            yy, xx = np.mgrid[0:44, 0:44]
            r = np.hypot(xx - 21.5, yy - 21.5)
            cols = [(255, 255, 236), (255, 226, 150), (255, 150, 70), (232, 56, 48), (150, 22, 44)]
            if i == 2:
                cols = [(255, 255, 255), (255, 250, 214), (255, 226, 130), (255, 170, 70), (236, 90, 50)]
            for lim, c in zip((14, 11, 8, 5.5, 3), reversed(cols)):
                a.px[r < lim] = (*c, 255)
            ang = np.arctan2(yy - 21.5, xx - 21.5)
            spoke = (np.abs(np.sin(ang * 1.5)) < 0.12) & (r > 6) & (r < 14.5)
            a.px[spoke] = (*DARK[3], 255)
        a.rivet((20, 2), (20, 39), (2, 20), (39, 20))
        sheet.paste(a.image(), (i * 44, 0))
    return sheet


def head():
    sheet = Image.new("RGBA", (264, 72))
    for i in range(3):
        a = Art(88, 72)
        # Antena y cuernos de acero.
        a.box(42, 2, 45, 16, DARK, bevel=1)
        a.oval(39, 0, 48, 9, RED if i else DARK, bevel=1, lift=0.6 if i else 0)
        horn = [(12, 34), (2, 22), (3, 6), (9, 18), (20, 26)]
        a.poly(horn, GOLD, bevel=1)
        a.poly(mirror(horn, 88), GOLD, bevel=1, lift=-0.7)
        # Casco.
        dome = [(14, 40), (16, 26), (26, 15), (38, 11), (49, 11), (61, 15), (71, 26), (73, 40), (70, 58), (17, 58)]
        a.poly(dome, STEEL, bevel=3)
        a.box(40, 11, 47, 32, RED, bevel=1)
        # Ceño: visera inclinada que le da cara de enfado.
        a.poly([(12, 30), (40, 38), (47, 38), (75, 30), (75, 52), (12, 52)], DARK, bevel=1, lift=-1.0)
        yy, xx = np.mgrid[0:72, 0:88]
        if i:
            glow = [(255, 110, 84), (226, 44, 48), (120, 18, 38)] if i == 1 else [(255, 255, 236), (255, 190, 120), (240, 70, 56)]
            for s in (-1, 1):
                cx = 43.5 + s * 16
                slope = (yy - 44) - s * -0.28 * (xx - cx)
                inside = (np.abs(xx - cx) < 10) & (np.abs(slope) < 4.2)
                a.px[inside] = (*glow[2], 255)
                a.px[(np.abs(xx - cx) < 8) & (np.abs(slope) < 2.8)] = (*glow[1], 255)
                a.px[(np.abs(xx - cx + s * 3) < 4) & (np.abs(slope) < 1.6)] = (*glow[0], 255)
        ceno = [(10, 25), (40, 36), (47, 36), (77, 25), (77, 33), (47, 42), (40, 42), (10, 33)]
        a.poly(ceno, STEEL, bevel=1, lift=0.4)
        # Mejillas con tornillo.
        cheek = [(10, 42), (22, 51), (34, 54), (34, 66), (22, 66), (12, 57)]
        a.poly(cheek, STEEL, bevel=2)
        a.poly(mirror(cheek, 88), STEEL, bevel=2, lift=-0.7)
        a.box(36, 50, 51, 60, DARK, bevel=1)
        a.vents(38, 52, 49, 2)
        a.rivet((17, 52), (69, 52), (26, 60), (60, 60), (28, 20), (58, 20))
        sheet.paste(a.image(), (i * 88, 0))
    return sheet


def jaw():
    a = Art(48, 26)
    a.poly([(1, 2), (46, 2), (42, 18), (34, 24), (13, 24), (5, 18)], STEEL, bevel=2, lift=-0.4)
    a.fill(6, 2, 41, 8, INK)
    for x in range(7, 40, 6):
        a.box(x, 3, x + 3, 7, GOLD, bevel=1, lift=0.6)
    a.vents(16, 13, 31, 3, 3)
    return a.image()


def fist():
    sheet = Image.new("RGBA", (104, 48))
    for i in range(2):
        a = Art(52, 48)
        ramp = STEEL
        a.box(13, 1, 38, 12, DARK, r=2)
        a.stripes(10, 6, 41, 13, 5)
        a.box(3, 13, 48, 36, ramp, r=6, bevel=3)
        # Nudillos: cuatro dedos cerrados.
        for k in range(4):
            x = 2 + k * 12
            a.box(x, 25, x + 11, 45, ramp, r=3, bevel=2, lift=0.5 - k * 0.3)
            a.fill(x + 3, 34, x + 8, 34, INK)
        a.oval(18, 15, 33, 26, RED if i == 0 else GOLD, bevel=1)
        a.rivet((8, 18), (42, 18))
        sheet.paste(a.image(), (i * 52, 0))
    return sheet


def segment():
    a = Art(20, 20)
    a.oval(1, 1, 18, 18, STEEL, bevel=2)
    a.oval(6, 6, 13, 13, DARK, bevel=1)
    return a.image()


def missile():
    a = Art(16, 28)
    a.poly([(2, 3), (13, 3), (13, 9), (10, 12), (5, 12), (2, 9)], RED, bevel=1)
    a.box(4, 5, 11, 19, STEEL, bevel=1)
    a.poly([(4, 19), (11, 19), (8, 26), (7, 26)], RED, bevel=1, lift=0.5)
    a.fill(4, 15, 11, 16, GOLD[1])
    return a.image()


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for f in (torso, core, head, jaw, fist, segment, missile):
        f().save(os.path.join(OUT, f.__name__ + ".png"))
