#!/usr/bin/env python3
"""Sonidos del escudo (propios): poción de escudo, golpe al escudo y escudo roto.

    python3 tools/music/compose_item_sfx.py   # crea assets/sounds/escudo_*.wav
"""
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


if __name__ == "__main__":
    shield_up()
    shield_hit()
    shield_break()
