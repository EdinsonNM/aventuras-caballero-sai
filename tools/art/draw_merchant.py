#!/usr/bin/env python3
"""Dibuja al comerciante, su puesto, los iconos de armas y a Sai con el arco y
con el mangual
(pixel art propio, hecho con este script).

    python3 tools/art/draw_merchant.py

Crea assets/sprites/merchant/*.png, assets/sprites/sai_arco/*.png,
assets/sprites/sai_mangual/*.png y assets/sprites/village/villager_merchant.png. El
comerciante sale del aldeano, con otra ropa; Sai sale de sus hojas de
siempre, sin la espada y con la otra arma en la mano.
"""
import colorsys
import os

from PIL import Image, ImageDraw

SPR = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "sprites")
OUT = os.path.join(SPR, "merchant")
OUT_SAI = os.path.join(SPR, "sai_arco")
OUT_FLAIL = os.path.join(SPR, "sai_mangual")
INK = (12, 8, 14, 255)
WOOD = [(196, 124, 62, 255), (158, 92, 44, 255), (112, 62, 32, 255)]
RED = [(232, 72, 72, 255), (184, 44, 56, 255)]
CREAM = [(255, 242, 214, 255), (226, 200, 164, 255)]
GOLD = [(255, 220, 96, 255), (236, 166, 44, 255)]
STEEL = [(226, 234, 244, 255), (150, 160, 182, 255)]
IRON = [(140, 148, 170, 255), (92, 98, 122, 255)]
STRING = (240, 240, 232, 255)
SKIN = (253, 212, 172, 255)


def new(w, h):
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def outline(img):
    """Borde negro de un pixel alrededor de lo dibujado."""
    src = img.copy()
    a = src.load()
    b = img.load()
    for y in range(img.height):
        for x in range(img.width):
            if a[x, y][3]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                q = (x + dx, y + dy)
                if 0 <= q[0] < img.width and 0 <= q[1] < img.height and a[q][3]:
                    b[x, y] = INK
                    break
    return img


def merchant():
    """El aldeano con sombrero morado, túnica granate y barba canosa."""
    img = Image.open(os.path.join(SPR, "village", "villager_man.png")).convert("RGBA")
    px = img.load()
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = px[x, y]
            if not a or r + g + b < 60:
                continue
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            deg = h * 360
            if y < 10 and 24 <= deg < 60 and s > 0.6:  # sombrero de paja
                h, s = 275 / 360, 0.62
                v *= 0.86
            elif 60 <= deg < 170 and s > 0.35:  # camisa verde
                h, s, v = 350 / 360, 0.78, min(1.0, v * 1.12)
            elif y < 15 and deg < 40 and s > 0.6:  # barba
                h, s, v = 220 / 360, 0.08, min(1.0, v * 1.35 + 0.12)
            elif y >= 20 and deg < 40 and s > 0.6:  # pantalón
                h, s = 225 / 360, 0.5
            px[x, y] = tuple(round(c * 255) for c in colorsys.hsv_to_rgb(h, s, v)) + (a,)
    img.save(os.path.join(SPR, "village", "villager_merchant.png"))


def bow_pixels(put, gx, cy, half, pull=0):
    """Arco vertical: la madera se curva hacia la derecha (gx es la
    empuñadura) y la cuerda queda a la izquierda; pull la tensa."""
    for dy in range(-half, half + 1):
        k = abs(dy) / half
        x = gx - round(4 * k * k)
        put(x, cy + dy, WOOD[0] if k < 0.75 else GOLD[1])
        put(x - 1, cy + dy, WOOD[2] if k < 0.75 else WOOD[1])
        if abs(dy) < half:
            put(gx - 5 - round(pull * (1 - k)), cy + dy, STRING)
    for dy in (-1, 0, 1):
        put(gx, cy + dy, RED[1])


def arrow_pixels(put, x0, x1, y):
    """Flecha horizontal con la punta a la derecha."""
    for x in range(x0, x1 + 1):
        put(x, y, WOOD[0])
    for d in (0, 1):
        put(x0 + d, y - 1, RED[0])
        put(x0 + d, y + 1, RED[1])
    put(x1, y, STEEL[0])
    put(x1 - 1, y - 1, STEEL[0])
    put(x1 - 1, y + 1, STEEL[1])


def ball_pixels(put, cx, cy, r):
    """Bola de hierro con pinchos."""
    for d in (-r - 1, r + 1):
        put(cx + d, cy, STEEL[0])
        put(cx, cy + d, STEEL[0])
    for y in range(-r, r + 1):
        for x in range(-r, r + 1):
            if x * x + y * y <= r * r + 1:
                put(cx + x, cy + y, IRON[0] if x + y < 0 else IRON[1])
    put(cx - 1, cy - 1, STEEL[0])


def putter(img, dx=0, dy=0):
    def put(x, y, c):
        if 0 <= x + dx < img.width and 0 <= y + dy < img.height:
            img.putpixel((x + dx, y + dy), c)
    return put


def icons():
    a = new(16, 7)
    arrow_pixels(putter(a), 1, 14, 3)
    outline(a).save(os.path.join(OUT, "arrow.png"))
    b = new(16, 16)
    bow_pixels(putter(b), 11, 7, 6)
    outline(b).save(os.path.join(OUT, "icon_bow.png"))
    s = new(16, 16)
    put = putter(s)
    for i in range(8):  # hoja azul, como la de Sai
        put(6 + i, 9 - i, (60, 176, 255, 255))
        put(5 + i, 9 - i, (150, 236, 250, 255))
    for x, y in ((3, 8), (4, 9), (5, 10), (6, 11)):
        put(x, y, GOLD[0])
    for x, y in ((4, 11), (3, 12), (2, 13)):
        put(x, y, WOOD[1])
    outline(s).save(os.path.join(OUT, "icon_sword.png"))
    m = new(16, 16)
    put = putter(m)
    for i in range(7):  # mango, cadena y bola
        put(2 + i, 13 - i, WOOD[0])
        put(3 + i, 13 - i, WOOD[2])
    for x, y in ((9, 5), (10, 4), (11, 5)):
        put(x, y, STEEL[1])
    ball_pixels(put, 11, 9, 2)
    outline(m).save(os.path.join(OUT, "icon_flail.png"))
    b = new(9, 9)  # la bola suelta, para el golpe
    ball_pixels(putter(b), 4, 4, 2)
    outline(b).save(os.path.join(OUT, "flail_ball.png"))
    q = new(16, 16)
    put = putter(q)
    for k, x in enumerate((4, 7, 10)):  # manojo de flechas
        top = 3 - (k == 1)
        for y in range(top, 14):
            put(x, y, WOOD[0])
        put(x, top - 1, STEEL[0])
        put(x - 1, top, STEEL[1])
        put(x + 1, top, STEEL[1])
        for y in (12, 13):
            put(x - 1, y, RED[0])
            put(x + 1, y, RED[1])
    for x in range(3, 12):
        put(x, 8, GOLD[1])
    outline(q).save(os.path.join(OUT, "icon_arrows.png"))


def stall():
    """Puesto en dos capas: stall_back (postes, toldo y mercancía) y
    stall_front (mostrador, que tapa las piernas del comerciante)."""
    w, h = 66, 54
    back = new(w, h)
    d = ImageDraw.Draw(back)
    d.rectangle((8, 12, 57, 40), fill=(74, 46, 52, 255))  # tela del fondo
    for x in range(8, 58, 7):
        d.line((x, 12, x, 40), fill=(60, 36, 44, 255))
    for x in (5, 58):
        d.rectangle((x, 8, x + 2, 52), fill=WOOD[1])
        d.line((x, 8, x, 52), fill=WOOD[0])
    # Toldo de rayas con ondas.
    for i in range(8):
        x0 = 1 + i * 8
        col = RED if i % 2 == 0 else CREAM
        for y in range(2, 13):
            lean = (12 - y) // 4
            a = max(x0, 1 + lean)
            b = min(x0 + 7, 64 - lean)
            if a <= b:
                d.line((a, y, b, y), fill=col[0] if y < 10 else col[1])
        d.rectangle((x0 + 1, 13, x0 + 6, 14), fill=col[1])
        d.rectangle((x0 + 2, 15, x0 + 5, 15), fill=col[1])
    # Arco colgado a la izquierda y carcaj a la derecha.
    bow = new(w, h)
    bow_pixels(putter(bow), 18, 26, 8)
    back.alpha_composite(outline(bow))
    qv = new(w, h)
    dq = ImageDraw.Draw(qv)
    for x in (47, 50, 53):
        dq.line((x, 21, x, 26), fill=WOOD[0])
        dq.rectangle((x - 1, 20, x + 1, 22), fill=RED[0])
    dq.rectangle((46, 26, 54, 37), fill=WOOD[1])
    dq.line((46, 26, 46, 37), fill=WOOD[0])
    dq.rectangle((46, 28, 54, 29), fill=GOLD[1])
    back.alpha_composite(outline(qv))
    outline(back).save(os.path.join(OUT, "stall_back.png"))

    front = new(w, h)
    d = ImageDraw.Draw(front)
    d.rectangle((2, 37, 63, 40), fill=WOOD[0])
    d.line((2, 40, 63, 40), fill=WOOD[1])
    d.rectangle((4, 41, 61, 52), fill=WOOD[1])
    for x in range(4, 62, 8):
        d.line((x, 41, x, 52), fill=WOOD[2])
    d.line((4, 41, 61, 41), fill=WOOD[2])
    d.ellipse((28, 43, 37, 51), fill=GOLD[1])  # letrero: una moneda
    d.ellipse((29, 43, 36, 50), fill=GOLD[0])
    d.rectangle((32, 45, 33, 48), fill=GOLD[1])
    d.rectangle((6, 33, 11, 36), fill=GOLD[1])  # montoncito de monedas
    d.line((6, 33, 11, 33), fill=GOLD[0])
    d.line((6, 35, 11, 35), fill=GOLD[0])
    outline(front).save(os.path.join(OUT, "stall_front.png"))


def without_sword(cell):
    """Borra la hoja azul que sale por delante y su borde."""
    px = cell.load()
    blade = {(x, y) for x in range(30, 48) for y in range(12, 26)
             if px[x, y][3] and px[x, y][2] > 150 and px[x, y][2] - px[x, y][0] > 60}
    for x, y in blade:
        px[x, y] = INK if x < 32 else (0, 0, 0, 0)
    for x, y in blade:
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                q = (x + dx, y + dy)
                if q[0] >= 33 and q[0] < 48 and px[q][3] and sum(px[q][:3]) < 200:
                    px[q] = (0, 0, 0, 0)
    ys = [y for _, y in blade]
    return cell, (min(ys) + max(ys)) // 2


def with_bow(cell, pull=0, arrow=False):
    cell, hand = without_sword(cell)
    top = new(48, 32)
    put = putter(top)
    for x in range(31, 39):  # brazo estirado que sujeta el arco
        put(x, hand, SKIN if x > 35 else (140, 140, 144, 255))
    bow_pixels(put, 40, hand, 7, pull)
    if arrow:
        arrow_pixels(put, 34 - pull, 44, hand)
    cell.alpha_composite(outline(top))
    return cell


def with_flail(cell, pose="rest"):
    """Mango en la mano; en reposo la bola cuelga. En el golpe, la cadena y la
    bola las dibuja scripts/flail.gd desde la punta del mango."""
    cell, hand = without_sword(cell)
    cell.paste((0, 0, 0, 0), (40, 0, 48, 32))  # restos de la punta de la espada
    top = new(48, 32)
    put = putter(top)
    if pose == "up":  # brazo atrás, para coger impulso
        for k in range(4):
            put(31, hand - k, SKIN if k == 3 else (140, 140, 144, 255))
        for k in range(6):
            put(31 + k // 3, hand - 4 - k, WOOD[0] if k < 5 else GOLD[1])
    elif pose == "out":
        for x in range(31, 35):
            put(x, hand, SKIN if x > 33 else (140, 140, 144, 255))
        for x in range(35, 41):
            put(x, hand - 1, WOOD[0] if x < 40 else GOLD[1])
    else:
        put(31, hand, SKIN)
        put(32, hand, SKIN)
        for k in range(6):
            put(32 + k, hand - k // 2, WOOD[0] if k < 5 else GOLD[1])
        for k in range(1, 4):
            put(38, hand - 3 + k, STEEL[k % 2])
        ball_pixels(put, 38, hand + 3, 2)
    cell.alpha_composite(outline(top))
    return cell


def sai():
    os.makedirs(OUT_SAI, exist_ok=True)
    os.makedirs(OUT_FLAIL, exist_ok=True)
    sheets = {"descansando": "sai descansando", "caminando": "sai caminando",
              "saltando": "jugador-sai- saltando  con armadura-Sheet"}
    for name, src in sheets.items():
        img = Image.open(os.path.join(SPR, src + ".png")).convert("RGBA")
        for draw, folder in ((with_bow, OUT_SAI), (with_flail, OUT_FLAIL)):
            out = new(*img.size)
            for i in range(img.width // 48):
                out.paste(draw(img.crop((i * 48, 0, i * 48 + 48, 32))), (i * 48, 0))
            out.save(os.path.join(folder, name + ".png"))
    # Disparo: tensa, tensa del todo, suelta, descansa.
    img = Image.open(os.path.join(SPR, "sai-peleando.png")).convert("RGBA")
    pose = img.crop((144, 0, 192, 32))
    out = new(192, 32)
    for i, (pull, arrow) in enumerate(((1, True), (3, True), (0, False), (0, False))):
        out.paste(with_bow(pose.copy(), pull, arrow), (i * 48, 0))
    out.save(os.path.join(OUT_SAI, "peleando.png"))
    # Mangual: coge impulso y suelta la bola hacia delante.
    out = new(192, 32)
    for i, p in enumerate(("up", "out", "out", "out")):
        out.paste(with_flail(pose.copy(), p), (i * 48, 0))
    out.save(os.path.join(OUT_FLAIL, "peleando.png"))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    merchant()
    icons()
    stall()
    sai()
