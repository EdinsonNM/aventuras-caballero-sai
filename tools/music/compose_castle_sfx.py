#!/usr/bin/env python3
"""Sonidos del Castillo de Morgrath (propios, hechos con este script).

    python3 tools/music/compose_castle_sfx.py   # crea assets/sounds/castle/*.wav
"""
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
import compose_chiptunes as C  # noqa: E402

C.OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "sounds", "castle")
random.seed(44)


def S(name, secs, fn, length=None):
    tr = C.Track(secs + 0.5)
    fn(tr)
    tr.save(name, length or secs)


S("escudo_bloquea", 0.4, lambda tr: (tr.tone(0, 0.25, 1400, "square", 0.2, duty=0.25, decay=18),
                                    tr.tone(0, 0.3, 2100, "tri", 0.15, decay=14),
                                    tr.noise(0, 0.06, 0.25, decay=50, period=1)))
S("hechizo", 0.6, lambda tr: [tr.tone(0.04 * k, 0.2, 500 + 160 * k, "square", 0.08, duty=0.125, decay=10, vib=0.05) for k in range(6)])
S("teletransporte", 0.7, lambda tr: (tr.tone(0, 0.6, 300, "tri", 0.25, decay=3, slide=3.0, vib=0.1),
                                    tr.noise(0, 0.5, 0.06, decay=5, period=4)))
S("picado", 0.7, lambda tr: (tr.tone(0, 0.6, 900, "square", 0.1, duty=0.25, decay=2, slide=-2.0),
                            tr.noise(0, 0.6, 0.1, decay=3, period=2)))
S("sierra", 0.5, lambda tr: [tr.tone(0.05 * k, 0.05, 700 + 60 * (k % 2), "square", 0.07, duty=0.3, decay=4) for k in range(10)])
S("llamarada", 0.9, lambda tr: (tr.noise(0, 0.8, 0.3, decay=3, period=3),
                               tr.tone(0, 0.7, 90, "tri", 0.25, decay=3, slide=1.0)))
S("trueno", 2.0, lambda tr: (tr.noise(0, 0.15, 0.5, decay=8, period=1),
                            tr.noise(0.05, 1.9, 0.35, decay=1.6, period=6),
                            tr.tone(0, 1.6, 50, "tri", 0.35, decay=1.8)))
S("canon", 1.0, lambda tr: (tr.noise(0, 0.5, 0.5, decay=7, period=3),
                           tr.tone(0, 0.6, 80, "tri", 0.5, decay=5, slide=-1.5)))
S("jaula_rota", 0.8, lambda tr: (tr.noise(0, 0.15, 0.3, decay=25, period=1),
                                [tr.tone(0.03 * k, 0.2, random.uniform(900, 1700), "square", 0.06, duty=0.25, decay=14) for k in range(7)]))
S("derrumbe", 0.9, lambda tr: (tr.noise(0, 0.8, 0.3, decay=4, period=5),
                              [tr.tone(0.1 * k, 0.1, random.uniform(120, 220), "tri", 0.2, decay=20) for k in range(6)]))
S("puente", 1.6, lambda tr: ([tr.tone(0.08 * k, 0.06, 240 + 20 * (k % 3), "square", 0.06, duty=0.4, decay=30) for k in range(16)],
                            tr.noise(1.3, 0.3, 0.35, decay=10, period=4),
                            tr.tone(1.3, 0.3, 70, "tri", 0.4, decay=8)))
S("gracias", 0.9, lambda tr: [tr.tone(0.09 * k, 0.15, C.freq(n), "square", 0.1, duty=0.25, decay=6) for k, n in enumerate(["G5", "B5", "D6", "G6"])])
# Morgrath
S("morgrath_risa", 1.6, lambda tr: [tr.tone(0.18 * k, 0.14, 160 - 10 * k, "square", 0.18, duty=0.3, decay=6, vib=0.08) for k in range(7)])
S("morgrath_orbe", 0.6, lambda tr: (tr.tone(0, 0.5, 220, "square", 0.12, duty=0.125, decay=5, slide=2.0, vib=0.06),
                                   tr.tone(0, 0.4, 660, "tri", 0.1, decay=6)))
S("morgrath_invoca", 1.3, lambda tr: ([tr.tone(0.1 * k, 0.4, 110 * (1 + k % 3), "tri", 0.15, decay=2) for k in range(8)],
                                     tr.noise(0, 1.2, 0.08, decay=2, period=8)))
S("morgrath_rayo", 1.0, lambda tr: (tr.noise(0, 0.08, 0.5, decay=30, period=1),
                                   tr.tone(0, 0.5, 1800, "square", 0.12, duty=0.5, decay=8, slide=-3.0),
                                   tr.noise(0.06, 0.8, 0.25, decay=4, period=3)))
S("morgrath_transforma", 2.6, lambda tr: (tr.tone(0, 2.4, 55, "square", 0.25, duty=0.5, decay=0.5, slide=1.0, vib=0.03),
                                         tr.tone(0, 2.4, 82, "tri", 0.25, decay=0.6, slide=1.0),
                                         tr.noise(0, 2.4, 0.1, decay=0.8, period=5),
                                         tr.noise(2.2, 0.3, 0.4, decay=10, period=2)))
S("cristal_alba", 3.0, lambda tr: [tr.tone(0.12 * k, 2.4, C.freq(n), "tri", 0.12, decay=1.0, vib=0.01)
                                   for k, n in enumerate(["C5", "E5", "G5", "C6", "E6", "G6", "C7"])])
