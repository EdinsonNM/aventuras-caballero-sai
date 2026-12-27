#!/usr/bin/env python3
"""Sonidos de objetos (propios): poción de escudo, golpe al escudo, escudo roto,
disparo del arco, flecha que se clava, compra en la tienda,
golpe de mangual y viento.

    python3 tools/music/compose_item_sfx.py   # crea assets/sounds/*.wav
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import compose_chiptunes as C  # noqa: E402

C.OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "sounds")
random.seed(11)


def shield_up():
    tr = C.Track(1.0)
    for k, n in enumerate(["C5", "E5", "G5", "C6", "E6"]):
        tr.tone(0.05 * k, 0.3, C.freq(n), "tri", 0.22, decay=6)
        tr.tone(0.05 * k, 0.3, C.freq(n) * 2, "square", 0.04, duty=0.125, decay=8)
    tr.tone(0.0, 0.7, C.freq("C4"), "tri", 0.15, decay=3, vib=0.02)
    tr.save("escudo_poción".replace("ó", "o"), 0.8)


def shield_hit():
    tr = C.Track(0.4)
    tr.tone(0, 0.2, 1200, "tri", 0.3, decay=16, slide=-1.0)
    tr.tone(0, 0.2, 1800, "tri", 0.15, decay=20, slide=-1.0)
    tr.noise(0, 0.08, 0.15, decay=40, period=2)
    tr.save("escudo_golpe", 0.3)


def shield_break():
    tr = C.Track(0.9)
    tr.noise(0, 0.4, 0.4, decay=10, period=1)
    for k in range(8):
        tr.tone(0.02 * k, 0.15, random.uniform(1500, 3200), "tri", 0.15, decay=18)
    tr.tone(0, 0.5, 600, "square", 0.12, duty=0.25, decay=6, slide=-2.0)
    tr.save("escudo_roto", 0.8)


def bow():
    tr = C.Track(0.35)
    tr.tone(0, 0.12, 330, "tri", 0.4, decay=22, slide=-1.5)
    tr.tone(0, 0.2, 165, "square", 0.1, duty=0.25, decay=18, vib=0.08)
    tr.noise(0.01, 0.16, 0.22, decay=18, period=2)
    tr.save("arco", 0.3)


def arrow_hit():
    tr = C.Track(0.25)
    tr.noise(0, 0.05, 0.3, decay=50, period=4)
    tr.tone(0, 0.12, 240, "tri", 0.35, decay=26, slide=-1.0)
    tr.save("flecha_clavada", 0.2)


def purchase():
    tr = C.Track(0.6)
    for k, n in enumerate(["E5", "B5", "E6"]):
        tr.tone(0.07 * k, 0.25, C.freq(n), "tri", 0.25, decay=9)
        tr.tone(0.07 * k, 0.2, C.freq(n) * 2, "square", 0.05, duty=0.125, decay=12)
    tr.save("compra", 0.5)


def flail():
    tr = C.Track(0.5)
    for k in range(5):  # la cadena
        tr.tone(0.03 * k, 0.05, 1900 + 260 * (k % 2), "square", 0.05, duty=0.125, decay=50)
    tr.noise(0.08, 0.24, 0.28, decay=12, period=3)
    tr.tone(0.1, 0.22, 200, "tri", 0.3, decay=14, slide=-1.2)
    tr.save("mangual", 0.45)


def robot_charge():
    tr = C.Track(0.8)
    for k in range(6):  # pitidos cada vez más agudos
        tr.tone(0.09 * k, 0.06, 420 * 1.18 ** k, "square", 0.12, duty=0.25, decay=14)
    tr.tone(0, 0.55, 110, "tri", 0.16, decay=1.5, slide=1.4)
    tr.save("robot_carga", 0.62)


def robot_shot():
    tr = C.Track(0.5)
    tr.tone(0, 0.2, 980, "square", 0.22, duty=0.25, decay=13, slide=-7.0)
    tr.noise(0, 0.1, 0.16, decay=30, period=2)
    tr.save("robot_disparo", 0.3)


def robot_spring():
    tr = C.Track(0.8)
    for k in range(7):  # el resorte se tensa
        tr.tone(0.07 * k, 0.05, 240 + 45 * k, "square", 0.11, duty=0.2, decay=22)
    tr.save("robot_resorte", 0.55)


def robot_stretch():
    tr = C.Track(0.6)
    tr.tone(0, 0.32, 300, "tri", 0.3, decay=7, slide=2.4, vib=0.12)
    tr.tone(0, 0.2, 600, "square", 0.08, duty=0.2, decay=12, slide=2.0, vib=0.15)
    tr.noise(0, 0.06, 0.2, decay=40, period=2)
    tr.save("robot_estira", 0.4)


def drone_claw():
    tr = C.Track(0.5)
    tr.noise(0, 0.05, 0.3, decay=45, period=2)
    for k, f in enumerate((1320, 990)):  # la garra se cierra: clac, clac
        tr.tone(0.05 * k, 0.16, f, "square", 0.14, duty=0.125, decay=22)
        tr.tone(0.05 * k, 0.12, f / 6, "tri", 0.3, decay=20, slide=-1.0)
    tr.save("dron_pinza", 0.35)


def wind():
    """Ráfaga: ruido grave que sube y baja, con un silbido."""
    tr = C.Track(3.0)
    n = int(2.8 * C.SR)
    v = 0.0
    for k in range(n):
        x = k / n
        swell = math.sin(math.pi * x) ** 1.5
        v += (random.uniform(-1, 1) - v) * (0.05 + 0.12 * swell)
        tr.buf[k] += v * swell * 1.4
    for f in (520, 660):
        tr.tone(0.3, 2.0, f, "sine", 0.05, decay=0.6, attack=0.8, release=0.4, vib=0.06, slide=0.15)
    tr.save("viento", 2.9)


if __name__ == "__main__":
    shield_up()
    shield_hit()
    shield_break()
    bow()
    arrow_hit()
    purchase()
    flail()
    robot_charge()
    robot_shot()
    robot_spring()
    robot_stretch()
    drone_claw()
    wind()
