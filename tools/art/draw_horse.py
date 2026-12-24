#!/usr/bin/env python3
"""Dibuja a Lucero, el caballo de Sai, y los obstáculos del camino (pixel art
propio, hecho con este script).

    python3 tools/art/draw_horse.py   # crea assets/sprites/ride/*.png

El caballo se arma por partes (patas, cuerpo, cuello, cabeza, crin, cola) en
grande y se reduce a pixeles con borde oscuro. Cuadros de horse.png:
0-1 quieto, 2-9 galope, 10 salto subiendo, 11 salto bajando.
horse_front.png va delante de Sai: arriba solo la manta (sin jinete) y abajo
con su pierna.
"""
import math
import os

from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "sprites", "ride")
W, H, K = 56, 44, 8  # tamaño del cuadro y cuánto más grande se dibuja
GROUND = 42
INK = (24, 20, 34)
COAT = ((250, 248, 244), (218, 216, 228), (164, 160, 186))
FAR = ((176, 172, 196), (146, 142, 170), (120, 116, 146))
MANE = ((255, 226, 140), (232, 178, 82), (178, 120, 52))
HOOF = ((110, 92, 96), (82, 68, 76), (60, 50, 60))
HOOF_FAR = ((84, 70, 78), (66, 54, 64), (52, 42, 54))
BLUE = ((74, 140, 255), (38, 92, 226), (24, 56, 156))
GOLD = ((255, 224, 120), (240, 180, 60), (240, 180, 60))
STEEL = ((190, 194, 206), (140, 144, 160), (96, 98, 116))
STRAP = ((150, 84, 50), (120, 62, 38), (92, 46, 30))


class Canvas:
    """Capas de partes; cada una se reduce por mayoría y se sombrea sola."""

    def __init__(self):
        self.img = Image.new("RGBA", (W, H), (0, 0, 0, 0))

    def part(self, draw, colors, inner=False, light=0.3, dark=0.7):
        m = Image.new("L", (W * K, H * K), 0)
        draw(ImageDraw.Draw(m))
        m = m.resize((W, H), Image.BOX).load()
        px = self.img.load()
        solid = {(x, y) for x in range(W) for y in range(H) if m[x, y] > 118}
        if inner:  # contorno que separa la parte de lo que tiene detrás
            for x, y in solid:
                for dx, dy in ((1, 0), (-1, 0), (0, 1)):
                    q = (x + dx, y + dy)
                    if q not in solid and 0 <= q[0] < W and 0 <= q[1] < H and px[q][3]:
                        px[q] = (*COAT[2], 255) if inner == "soft" else (*INK, 255)
        for x, y in solid:
            top = y
            while (x, top - 1) in solid:
                top -= 1
            bot = y
            while (x, bot + 1) in solid:
                bot += 1
            t = (y - top + 0.5) / (bot - top + 1)
            px[x, y] = (*colors[0 if t < light else (2 if t > dark else 1)], 255)

    def dot(self, x, y, c):
        if 0 <= x < W and 0 <= y < H:
            self.img.putpixel((int(x), int(y)), (*c, 255))

    def outlined(self):
        src = self.img.load()
        out = self.img.copy()
        o = out.load()
        for x in range(W):
            for y in range(H):
                if src[x, y][3]:
                    continue
                if any(0 <= x + a < W and 0 <= y + b < H and src[x + a, y + b][3]
                       for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                    o[x, y] = (*INK, 255)
        return out


def limb(pts, widths):
    """Tubo que se afina a lo largo de una lista de puntos."""
    def go(d):
        for (a, b), (ra, rb) in zip(zip(pts, pts[1:]), zip(widths, widths[1:])):
            n = 24
            for i in range(n + 1):
                t = i / n
                x = (a[0] + (b[0] - a[0]) * t) * K
                y = (a[1] + (b[1] - a[1]) * t) * K
                r = (ra + (rb - ra) * t) * K
                d.ellipse((x - r, y - r, x + r, y + r), fill=255)
    return go


def poly(pts):
    return lambda d: d.polygon([(x * K, y * K) for x, y in pts], fill=255)


def step(p, ang, dist):
    """Avanza desde p; ang en grados, 0 = hacia abajo, + = hacia delante."""
    a = math.radians(ang)
    return (p[0] + math.sin(a) * dist, p[1] + math.cos(a) * dist)


def leg(c, root, a1, a2, far, hind):
    up, low = 7.6, 8.0
    knee = step(root, a1, up)
    foot = step(knee, a2, low)
    if foot[1] > GROUND - 1.6:  # nunca bajo el suelo
        foot = (foot[0], GROUND - 1.6)
    col = FAR if far else COAT
    c.part(limb([root, knee, foot], [3.4 if hind else 2.7, 1.7, 1.25]), col, inner=not far and "soft")
    tip = step(foot, a2 * 0.5 + 8, 0.7)
    c.part(limb([foot, tip], [1.5, 1.6]), HOOF_FAR if far else HOOF)


def horse(pose):
    """pose: dy, pitch, near/far = (cadera1, cadera2, hombro1, hombro2),
    neck, tail (grados)."""
    c = Canvas()
    dy, pitch = pose["dy"], math.radians(pose["pitch"])
    mid = (25.0, 23.5 + dy)

    def at(x, y):  # punto del cuerpo, con la inclinación
        return (mid[0] + x * math.cos(pitch) - y * math.sin(pitch) * -1,
                mid[1] - x * math.sin(pitch) + y * math.cos(pitch))
    hip, sho = at(-8.5, 1.5), at(8.0, 2.0)
    f = pose["far"]
    leg(c, (hip[0] + 1.5, hip[1]), f[0], f[1], True, True)
    leg(c, (sho[0] + 1.5, sho[1]), f[2], f[3], True, False)
    # Cola al viento.
    tb = at(-11.5, -3.5)
    t1 = step(tb, -pose["tail"], 5)
    t2 = step(t1, -pose["tail"] + 28, 6)
    c.part(limb([tb, t1, t2], [1.5, 2.6, 0.9]), MANE)
    # Cuerpo: grupa, barriga y pecho.
    c.part(limb([at(-8, -0.5), at(0, 0.6), at(8, -0.4)], [5.6, 5.0, 5.4]), COAT, light=0.38, dark=0.76)
    n = pose["neck"]
    base, top = at(9.5, -2.5), None
    top = step(base, 180 - n, 10.5)
    c.part(limb([base, top], [4.6, 2.9]), COAT, light=0.55, dark=0.92)
    # Cabeza: frente ancha y hocico.
    nose = step(top, 62, 7.0)
    c.part(limb([top, step(top, 62, 3), nose], [3.0, 2.7, 1.8]), COAT, light=0.5, dark=0.84)
    c.part(poly([(top[0] - 2.0, top[1] - 1.6), (top[0] - 0.6, top[1] - 6.2), (top[0] + 1.4, top[1] - 1.8)]), COAT)
    # Crin: mechones hacia atrás.
    for i in range(5):
        t = i / 4
        p = (top[0] + (base[0] - top[0]) * t - 1.9 - 1.6 * t, top[1] + (base[1] - top[1]) * t - 1.4)
        c.part(limb([p, step(p, -pose["tail"] * 0.75 - 10 + (i % 2) * 14, 3.6)], [1.7, 0.8]), MANE, light=0.5)
    c.part(limb([(top[0], top[1] - 2.6), (top[0] + 2.2, top[1] - 0.6)], [1.2, 0.7]), MANE)
    # Ojo, ollar y riendas.
    ex, ey = round(top[0] + 1.6), round(top[1] + 0.3)
    c.dot(ex, ey, INK)
    c.dot(ex, ey - 1, INK)
    c.dot(round(nose[0] + 0.8), round(nose[1]), (150, 100, 120))
    m = step(top, 62, 4.6)
    for k in range(-2, 3):
        c.dot(round(m[0] + k * 0.45), round(m[1] - k * 0.9), STRAP[1])
    v = pose["near"]
    leg(c, hip, v[0], v[1], False, True)
    leg(c, sho, v[2], v[3], False, False)
    # Muslo unido al cuerpo (tapa el borde de la pata en la grupa).
    c.part(limb([at(-8.2, -1.2), at(-8.0, 0.6)], [4.3, 3.6]), COAT, light=0.4, dark=1.1)
    c.part(limb([at(7.8, -0.6), at(7.8, 1.2)], [3.4, 2.6]), COAT, light=0.4, dark=1.1)

    fr = Canvas()  # manta y pierna, delante de Sai
    s = [at(-5.2, -5.8), at(3.6, -5.8), at(3.4, 1.6), at(-0.8, 3.0), at(-5.0, 1.6)]
    fr.part(poly(s), GOLD, light=-1, dark=2)
    s = [at(-4.4, -5.8), at(2.8, -5.8), at(2.5, 0.8), at(-0.8, 2.0), at(-4.2, 0.8)]
    fr.part(poly(s), BLUE, light=0.25, dark=0.8)
    empty = fr.outlined()  # sin jinete: solo la manta
    k0, k1, k2 = at(-1.0, -5.6), at(2.0, -2.6), at(0.6, 1.8)
    fr.part(limb([k0, k1, k2], [1.7, 1.6, 1.3]), STEEL, inner=True)
    fr.part(limb([k2, (k2[0] + 1.6, k2[1] + 0.3)], [1.2, 1.0]), STEEL, light=-1, dark=0.2)
    return c.outlined(), empty, fr.outlined(), at(-1.0, -5.0)


def gallop(i, n=8):
    ph = 2 * math.pi * i / n

    def swing(p, lo, hi, fold):
        """Ángulo del muslo y de la caña: se dobla al volver hacia delante."""
        a = (hi + lo) / 2 + (hi - lo) / 2 * math.sin(p)
        bend = fold * max(0.0, math.cos(p)) ** 0.8
        return a, a - bend - 6
    def legs(off):
        h1, h2 = swing(ph + off, -46, 38, 74)
        s1, s2 = swing(ph + off + math.pi * 0.95, -40, 56, 88)
        return h1, h2, s1, s2
    return {"dy": -1.6 * math.sin(ph * 1.0 + 0.6), "pitch": 5 * math.sin(ph + math.pi * 0.35),
            "near": legs(0), "far": legs(-0.75),
            "neck": 40 + 6 * math.sin(ph + 0.5), "tail": 74 + 8 * math.sin(ph)}


def poses():
    still = {"dy": 0, "pitch": 0, "near": (-4, 2, 0, 0), "far": (6, -4, 7, 3), "neck": 34, "tail": 16}
    yield still
    yield {**still, "neck": 42, "tail": 28, "dy": 0.3}
    for i in range(8):
        yield gallop(i)
    yield {"dy": -2, "pitch": 14, "near": (-44, -52, 62, -30), "far": (-30, -40, 48, -46), "neck": 32, "tail": 60}
    yield {"dy": -2, "pitch": -7, "near": (-10, -70, 34, 22), "far": (4, -60, 46, 30), "neck": 46, "tail": 104}


# ====== Obstáculos ======

def obstacle(kind):
    """Cuadros de 32x24 con la base en la fila 23."""
    global W, H
    ow, oh = W, H
    W, H = 32, 24
    c = Canvas()
    wood = ((176, 122, 74), (136, 88, 54), (92, 58, 42))
    if kind == "tronco":
        c.part(limb([(6, 16.4), (25, 16.4)], [5.4, 5.4]), wood)
        c.part(limb([(12, 12), (9.5, 7)], [1.6, 1.0]), wood)
        c.part(limb([(25, 16.4), (25.4, 16.4)], [4.4, 4.4]), ((236, 196, 140), (214, 166, 108), (184, 132, 82)))
        c.part(limb([(25.3, 16.4), (25.4, 16.4)], [2.0, 2.0]), ((184, 132, 82),) * 3)
        c.part(limb([(4, 12), (9, 11.4)], [1.6, 1.2]), ((120, 176, 84), (84, 140, 70), (60, 106, 62)))
        c.part(limb([(16, 11.4), (20, 11.6)], [1.2, 1.0]), ((120, 176, 84), (84, 140, 70), (60, 106, 62)))
        for x in (9, 14, 18):
            c.dot(x, 16 + x % 3, wood[2])
            c.dot(x + 1, 16 + x % 3, wood[2])
    elif kind == "roca":
        rock = ((176, 174, 194), (128, 124, 150), (84, 80, 108))
        c.part(poly([(4, 23), (5, 14), (10, 8), (16, 6), (22, 9), (27, 15), (28, 23)]), rock, light=0.28, dark=0.72)
        c.part(poly([(2, 23), (3, 18.5), (8, 17), (11, 23)]), rock, inner=True)
        for p in ((15, 11), (16, 12), (16, 13), (17, 14), (21, 17), (22, 18)):
            c.dot(*p, rock[2])
    elif kind == "espinas":
        th = ((152, 92, 168), (108, 60, 130), (70, 38, 92))
        c.part(limb([(3, 21), (9, 11), (16, 20)], [1.8, 1.6, 1.6]), th)
        c.part(limb([(12, 21), (20, 9), (29, 21)], [1.7, 1.6, 1.8]), th, inner=True)
        c.part(limb([(6, 21.5), (26, 21.5)], [1.5, 1.5]), th, inner=True)
        for x, y, dx in ((6, 14, -1), (12, 14, 1), (16, 13, -1), (24, 14, 1), (20, 6, 0), (9, 8, 0), (27, 17, 1)):
            c.dot(x, y, (240, 214, 250))
            c.dot(x + dx, y - 1, (240, 214, 250))
    elif kind == "valla":
        for x in (7, 24):
            c.part(limb([(x, 8), (x, 22.5)], [1.8, 1.8]), wood)
        c.part(limb([(3, 12), (29, 11)], [1.6, 1.6]), wood, inner=True)
        c.part(limb([(3, 18), (29, 17.4)], [1.6, 1.6]), wood, inner=True)
    r = c.outlined()
    W, H = ow, oh
    return r


def main():
    os.makedirs(OUT, exist_ok=True)
    ps = list(poses())
    a = Image.new("RGBA", (W * len(ps), H))
    b = Image.new("RGBA", (W * len(ps), H * 2))
    seats = []
    for i, p in enumerate(ps):
        h, empty, f, seat = horse(p)
        a.paste(h, (i * W, 0))
        b.paste(empty, (i * W, 0))
        b.paste(f, (i * W, H))
        seats.append((round(seat[0] - W / 2, 1), round(seat[1] - GROUND, 1)))
    a.save(os.path.join(OUT, "horse.png"))
    b.save(os.path.join(OUT, "horse_front.png"))
    kinds = ("tronco", "roca", "espinas", "valla")
    o = Image.new("RGBA", (32 * len(kinds), 24))
    for i, k in enumerate(kinds):
        o.paste(obstacle(k), (i * 32, 0))
    o.save(os.path.join(OUT, "obstacles.png"))
    print("asiento de Sai por cuadro (para SEATS en horse.gd):", seats)


if __name__ == "__main__":
    main()
