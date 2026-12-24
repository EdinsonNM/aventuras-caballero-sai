#!/usr/bin/env python3
"""Sonidos del camino a caballo (propios, hechos con este script).

    python3 tools/music/compose_ride_sfx.py   # crea assets/sounds/ride/*.wav
"""
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import compose_chiptunes as C  # noqa: E402

C.OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "sounds", "ride")
random.seed(55)


def hoof(tr, t, f, v):
    tr.tone(t, 0.05, f, "tri", v, decay=45, slide=-5.0)
    tr.noise(t, 0.05, v * 0.4, decay=70, period=3)


def galope():
    """Un bucle: ta-ta-tám, ta-ta-tám."""
    tr = C.Track(1.2)
    for b in range(2):
        t = b * 0.42
        hoof(tr, t, 260, 0.22)
        hoof(tr, t + 0.10, 320, 0.26)
        hoof(tr, t + 0.20, 210, 0.36)
    tr.save("galope", 0.84)


def relincho():
    tr = C.Track(1.4)
    # Agudo que tiembla y va bajando, con un resoplido al final.
    t = 0.0
    for k in range(11):
        f = 1050 - 52 * k + (90 if k % 2 == 0 else -60)
        tr.tone(t, 0.07, f, "square", 0.11, duty=0.25, decay=5, vib=0.03)
        tr.tone(t, 0.07, f * 0.5, "tri", 0.12, decay=5)
        t += 0.062
    tr.noise(t, 0.28, 0.16, decay=11, period=4)
    tr.save("relincho", 1.05)


galope()
relincho()
