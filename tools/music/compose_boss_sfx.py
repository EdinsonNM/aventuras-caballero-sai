#!/usr/bin/env python3
"""Efectos de sonido de los jefes (propios, generados con ondas simples).

    python3 tools/music/compose_boss_sfx.py   # crea assets/sounds/boss/*.wav
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import compose_chiptunes as C  # noqa: E402

C.OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "sounds", "boss")
random.seed(7)


def rumble(tr, t, dur, vol=0.5, f=55, decay=3.0):
    tr.tone(t, dur, f, "tri", vol, decay=decay, vib=0.08)
    tr.noise(t, dur, vol * 0.5, decay=decay, period=40)


def roar_ent():
    tr = C.Track(1.6)
    tr.tone(0, 1.3, 70, "square", 0.25, duty=0.3, decay=1.2, attack=0.15, vib=0.05, slide=-0.3)
    tr.tone(0, 1.3, 105, "square", 0.15, duty=0.2, decay=1.4, attack=0.2, vib=0.07, slide=-0.4)
    tr.noise(0, 1.3, 0.25, decay=2, period=18)
    tr.save("rugido_ent", 1.5)


def creak():
    tr = C.Track(0.8)
    t = 0.0
    while t < 0.6:
        tr.tone(t, 0.02, random.uniform(140, 220), "square", 0.3, duty=0.15, decay=60)
        t += random.uniform(0.018, 0.045)
    tr.save("crujido_madera", 0.7)


def slam():
    tr = C.Track(0.9)
    tr.kick(0, 0.9)
    tr.tone(0, 0.5, 48, "tri", 0.6, decay=7, slide=-1)
    tr.noise(0, 0.5, 0.45, decay=10, period=12)
    tr.save("golpe_suelo", 0.8)


def roots():
    tr = C.Track(0.8)
    tr.noise(0, 0.5, 0.4, decay=7, period=6)
    for k in range(6):
        tr.tone(0.03 * k, 0.04, 260 + 60 * k, "square", 0.15, duty=0.2, decay=40)
    tr.tone(0, 0.35, 90, "tri", 0.4, decay=8, slide=1.2)
    tr.save("raices", 0.7)


def crystal_hum():
    tr = C.Track(1.0)
    for f in (880, 1320, 1760):
        tr.tone(0, 0.8, f, "tri", 0.12, decay=1.5, attack=0.2, vib=0.03)
    tr.save("cristales_vibran", 0.9)


def crystal_fall():
    tr = C.Track(0.7)
    for k in range(5):
        tr.tone(0.04 * k, 0.12, random.uniform(1400, 2600), "tri", 0.2, decay=18)
    tr.noise(0.0, 0.25, 0.12, decay=14, period=2)
    tr.save("lluvia_cristales", 0.6)


def shatter():
    tr = C.Track(0.6)
    tr.noise(0, 0.3, 0.45, decay=16, period=1)
    for k in range(6):
        tr.tone(0.01 * k, 0.1, random.uniform(1800, 3400), "tri", 0.15, decay=25)
    tr.save("cristal_roto", 0.5)


def charge():
    tr = C.Track(1.2)
    rumble(tr, 0, 1.0, 0.45, 60, decay=1.2)
    tr.tone(0, 1.0, 120, "square", 0.12, duty=0.25, decay=1.0, slide=0.8)
    tr.save("embestida", 1.1)


def wall_crash():
    tr = C.Track(1.0)
    tr.kick(0, 1.0)
    tr.noise(0, 0.6, 0.6, decay=6, period=8)
    tr.tone(0, 0.6, 40, "tri", 0.6, decay=5)
    for k in range(4):
        tr.noise(0.15 + 0.08 * k, 0.06, 0.2, decay=40, period=4)
    tr.save("choque_pared", 0.9)


def quake():
    tr = C.Track(1.2)
    tr.kick(0, 1.0)
    rumble(tr, 0, 1.0, 0.55, 42, decay=2.5)
    for k in range(3):
        tr.tone(0.05 + 0.05 * k, 0.1, random.uniform(1500, 2500), "tri", 0.12, decay=20)
    tr.save("terremoto", 1.1)


def wave_whoosh():
    tr = C.Track(0.6)
    tr.noise(0, 0.45, 0.3, decay=5, period=3)
    tr.tone(0, 0.4, 900, "tri", 0.08, decay=6, slide=-1.5)
    tr.save("onda_cristal", 0.5)


def hurt():
    tr = C.Track(0.4)
    tr.tone(0, 0.18, 180, "square", 0.3, duty=0.4, decay=10, slide=-2)
    tr.noise(0, 0.1, 0.2, decay=30, period=4)
    tr.save("jefe_dolor", 0.3)


def phase_roar():
    tr = C.Track(1.6)
    tr.tone(0, 1.3, 90, "square", 0.25, duty=0.35, decay=1.0, attack=0.08, vib=0.09, slide=0.25)
    tr.tone(0, 1.3, 135, "square", 0.15, duty=0.2, decay=1.0, attack=0.1, vib=0.1, slide=0.25)
    tr.noise(0, 1.2, 0.3, decay=2, period=10)
    tr.save("cambio_fase", 1.5)


def death():
    tr = C.Track(2.2)
    tr.tone(0, 1.9, 140, "square", 0.25, duty=0.3, decay=0.8, slide=-0.9, vib=0.06)
    tr.tone(0, 1.9, 70, "tri", 0.4, decay=0.8, slide=-0.6)
    tr.noise(0.2, 1.5, 0.2, decay=1.5, period=20)
    tr.save("jefe_cae", 2.1)


def voice():
    # Un "blip" de voz grave por letra (se varía el tono al reproducirlo).
    tr = C.Track(0.2)
    tr.tone(0, 0.05, 110, "square", 0.4, duty=0.3, decay=25, release=0.01)
    tr.tone(0, 0.05, 220, "tri", 0.15, decay=25, release=0.01)
    tr.save("voz_jefe", 0.08)


if __name__ == "__main__":
    for f in (roar_ent, creak, slam, roots, crystal_hum, crystal_fall, shatter, charge,
              wall_crash, quake, wave_whoosh, hurt, phase_roar, death, voice):
        f()
