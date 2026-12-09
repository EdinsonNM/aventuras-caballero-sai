#!/usr/bin/env python3
"""Compone las pistas chiptune del juego (originales, sin licencias externas).

    python3 tools/music/compose_chiptunes.py   # crea WAV en tools/music/build/
    luego ffmpeg las pasa a OGG (ver tools/music/README en CREDITS.md)

Solo usa la biblioteca estándar: ondas cuadrada, triangular y ruido.
"""
import math
import os
import random
import struct
import wave

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), "build")

NOTE = {"C": 0, "C#": 1, "Db": 1, "D": 2, "D#": 3, "Eb": 3, "E": 4, "F": 5, "F#": 6,
        "Gb": 6, "G": 7, "G#": 8, "Ab": 8, "A": 9, "A#": 10, "Bb": 10, "B": 11}


def freq(n):
    """'A4' -> 440 Hz."""
    name, octv = n[:-1], int(n[-1])
    midi = 12 * (octv + 1) + NOTE[name]
    return 440.0 * 2 ** ((midi - 69) / 12)


class Track:
    def __init__(self, seconds):
        self.buf = [0.0] * int(seconds * SR + SR)

    def tone(self, t, dur, f, wave_="square", vol=0.2, duty=0.5, decay=6.0, attack=0.004,
             release=0.03, vib=0.0, slide=0.0):
        i0 = int(t * SR)
        n = int(dur * SR)
        ph = 0.0
        buf = self.buf
        for k in range(n + int(release * SR)):
            i = i0 + k
            if i >= len(buf):
                break
            tt = k / SR
            ff = f * (1.0 + vib * math.sin(2 * math.pi * 5.5 * tt)) * (2 ** (slide * tt))
            ph = (ph + ff / SR) % 1.0
            if wave_ == "square":
                s = 1.0 if ph < duty else -1.0
            elif wave_ == "tri":
                s = 4 * ph - 1 if ph < 0.5 else 3 - 4 * ph
            else:  # sine
                s = math.sin(2 * math.pi * ph)
            env = min(1.0, tt / attack) * math.exp(-decay * tt)
            if k > n:
                env *= max(0.0, 1.0 - (k - n) / (release * SR))
            buf[i] += s * env * vol

    def noise(self, t, dur, vol=0.15, decay=30.0, period=1):
        i0 = int(t * SR)
        v = 0.0
        for k in range(int(dur * SR)):
            i = i0 + k
            if i >= len(self.buf):
                break
            if k % period == 0:
                v = random.uniform(-1, 1)
            self.buf[i] += v * vol * math.exp(-decay * k / SR)

    def kick(self, t, vol=0.45):
        self.tone(t, 0.12, 120, "sine", vol, decay=22, slide=-6.0, release=0.01)

    def snare(self, t, vol=0.18):
        self.noise(t, 0.14, vol, decay=24)
        self.tone(t, 0.06, 190, "tri", vol * 0.6, decay=40)

    def hat(self, t, vol=0.06):
        self.noise(t, 0.04, vol, decay=90)

    def echo(self, delay, fb, start=0):
        d = int(delay * SR)
        for i in range(max(d, start), len(self.buf)):
            self.buf[i] += self.buf[i - d] * fb

    def save(self, name, length, fade_tail=0.0):
        n = int(length * SR)
        data = self.buf[:n]
        # Lo que sobra tras el final (colas y eco) se suma al principio:
        # así el bucle encaja sin cortes.
        for k, v in enumerate(self.buf[n:n + int(fade_tail * SR)]):
            data[k] += v
        peak = max(1e-6, max(abs(x) for x in data))
        g = 0.89 / peak
        os.makedirs(OUT, exist_ok=True)
        if os.path.basename(os.path.normpath(OUT)) == "build":
            open(os.path.join(OUT, ".gdignore"), "a").close()
        path = os.path.join(OUT, name + ".wav")
        with wave.open(path, "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(SR)
            w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, x * g)) * 32767)) for x in data))
        print("ok", path, "%.1f s" % (len(data) / SR))


def chord_notes(root, kind, octv):
    iv = {"m": [0, 3, 7], "M": [0, 4, 7], "dim": [0, 3, 6]}[kind]
    base = 12 * (octv + 1) + NOTE[root]
    return [440.0 * 2 ** ((base + x - 69) / 12) for x in iv]


def play_melody(tr, start, beat, notes, **kw):
    t = start
    for n, beats in notes:
        if n != "-":
            tr.tone(t, beats * beat * 0.92, freq(n), **kw)
        t += beats * beat
    return t


# --- Nivel 2: Bosque Marchito (misteriosa, oscura) ---------------------------
def bosque():
    bpm = 92
    beat = 60 / bpm
    bar = 4 * beat
    prog = [("A", "m"), ("F", "M"), ("G", "M"), ("E", "m"),
            ("A", "m"), ("F", "M"), ("D", "m"), ("E", "M")] * 2
    length = len(prog) * bar
    tr = Track(length + 4)
    for b, (root, kind) in enumerate(prog):
        t0 = b * bar
        lo = chord_notes(root, kind, 2)
        # Bajo triangular: raíz, raíz, quinta, raíz.
        for k, idx in enumerate([0, 0, 2, 0, 0, 0, 2, 1]):
            tr.tone(t0 + k * beat / 2, beat / 2 * 0.9, lo[idx], "tri", 0.30, decay=3)
        # Arpegio suave en semicorcheas.
        hi = chord_notes(root, kind, 4)
        seq = [0, 1, 2, 1]
        for k in range(16):
            tr.tone(t0 + k * beat / 4, beat / 4 * 0.8, hi[seq[k % 4]], "square", 0.035, duty=0.125, decay=12)
        # Campanita lejana en el 1.
        tr.tone(t0, beat * 2, chord_notes(root, kind, 5)[2], "tri", 0.05, decay=2.5)
        # Pasos de percusión lentos.
        tr.noise(t0 + beat, 0.08, 0.05, decay=40, period=6)
        tr.noise(t0 + 3 * beat, 0.08, 0.05, decay=40, period=6)
    mel_a = [("E5", 1.5), ("D5", 0.5), ("C5", 1), ("B4", 1), ("A4", 3), ("-", 1),
             ("D5", 1.5), ("C5", 0.5), ("B4", 1), ("G4", 1), ("E4", 3), ("-", 1),
             ("A4", 1), ("C5", 1), ("E5", 1), ("F5", 1), ("E5", 2), ("D5", 2),
             ("C5", 1), ("B4", 1), ("A4", 1), ("G#4", 1), ("A4", 2), ("-", 2)]
    mel_b = [("A5", 1), ("G5", 0.5), ("E5", 0.5), ("D5", 2), ("C5", 2), ("-", 2),
             ("B4", 1), ("C5", 1), ("D5", 2), ("E5", 2), ("-", 2),
             ("F5", 1.5), ("E5", 0.5), ("D5", 2), ("A4", 2), ("F4", 2),
             ("E4", 2), ("G#4", 2), ("B4", 2), ("-", 2)]
    t = play_melody(tr, 0, beat, mel_a, wave_="square", vol=0.11, duty=0.25, decay=1.6, vib=0.006)
    play_melody(tr, t, beat, mel_b, wave_="square", vol=0.11, duty=0.25, decay=1.6, vib=0.006)
    tr.save("bosque_marchito", length, fade_tail=3)


# --- Nivel 3: Cuevas Púrpura (eco, cristalina, tensa) ------------------------
def cuevas():
    bpm = 84
    beat = 60 / bpm
    bar = 4 * beat
    prog = [("D", "m"), ("Bb", "M"), ("C", "M"), ("A", "m"),
            ("D", "m"), ("G", "m"), ("Bb", "M"), ("A", "M")] * 2
    length = len(prog) * bar
    tr = Track(length + 6)
    random.seed(3)
    for b, (root, kind) in enumerate(prog):
        t0 = b * bar
        lo = chord_notes(root, kind, 1)
        # Bajo largo y grave, con pulso de corcheas apagado.
        tr.tone(t0, bar * 0.95, lo[0], "tri", 0.30, decay=0.6)
        for k in range(8):
            tr.tone(t0 + k * beat / 2, 0.05, lo[0] * 2, "square", 0.04, duty=0.5, decay=30)
        # Cristales: notas agudas y cortas que caen al azar dentro del acorde.
        hi = chord_notes(root, kind, 5)
        for k in range(8):
            if random.random() < 0.6:
                f = random.choice(hi) * random.choice([1, 1, 2])
                tr.tone(t0 + k * beat / 2, 0.08, f, "tri", 0.09, decay=14)
        # Gota de agua.
        if b % 2 == 1:
            tr.tone(t0 + 2.5 * beat, 0.05, 1800, "sine", 0.06, decay=50, slide=1.5)
        # Latido tenso.
        tr.kick(t0, 0.22)
        tr.kick(t0 + beat * 0.5, 0.12)
    mel = [("D5", 2), ("F5", 1), ("A5", 1), ("G5", 2), ("F5", 2),
           ("E5", 2), ("C5", 1), ("E5", 1), ("A4", 4),
           ("D5", 1), ("E5", 1), ("F5", 2), ("G5", 1), ("Bb5", 1), ("A5", 2),
           ("G5", 2), ("F5", 2), ("E5", 2), ("C#5", 2),
           ("-", 16),
           ("A5", 2), ("G5", 1), ("F5", 1), ("E5", 2), ("D5", 2),
           ("F5", 2), ("E5", 1), ("D5", 1), ("C#5", 4)]
    play_melody(tr, 0, beat, mel, wave_="square", vol=0.08, duty=0.125, decay=1.2, vib=0.01)
    tr.echo(beat * 0.75, 0.38)
    tr.save("cuevas_purpura", length, fade_tail=5)


# --- Jefes: épica y rápida ---------------------------------------------------
def jefe():
    bpm = 156
    beat = 60 / bpm
    bar = 4 * beat
    prog = [("E", "m"), ("C", "M"), ("D", "M"), ("B", "M"),
            ("E", "m"), ("C", "M"), ("A", "m"), ("B", "M"),
            ("E", "m"), ("G", "M"), ("A", "m"), ("B", "M"),
            ("C", "M"), ("D", "M"), ("B", "M"), ("B", "M")]
    length = len(prog) * bar
    tr = Track(length + 2)
    for b, (root, kind) in enumerate(prog):
        t0 = b * bar
        lo = chord_notes(root, kind, 2)
        for k in range(8):
            f = lo[0] if k % 4 != 3 else lo[2]
            tr.tone(t0 + k * beat / 2, beat / 2 * 0.8, f, "square", 0.13, duty=0.5, decay=8)
            tr.tone(t0 + k * beat / 2, beat / 2 * 0.8, f / 2, "tri", 0.22, decay=5)
        for k in range(4):
            tr.kick(t0 + k * beat)
            if k % 2 == 1:
                tr.snare(t0 + k * beat)
        for k in range(8):
            tr.hat(t0 + k * beat / 2 + beat / 4)
        hi = chord_notes(root, kind, 4)
        for k in range(16):
            tr.tone(t0 + k * beat / 4, beat / 4 * 0.7, hi[[0, 1, 2, 1][k % 4]], "square", 0.03, duty=0.125, decay=15)
    mel = [("E5", 1), ("G5", 1), ("B5", 1.5), ("A5", 0.5), ("G5", 2), ("E5", 2),
           ("F#5", 1), ("A5", 1), ("D6", 1.5), ("C6", 0.5), ("B5", 4),
           ("E5", 1), ("G5", 1), ("B5", 1.5), ("A5", 0.5), ("C6", 2), ("B5", 1), ("A5", 1),
           ("A5", 2), ("G5", 1), ("F#5", 1), ("D#5", 4),
           ("B5", 2), ("E6", 2), ("D6", 1), ("B5", 1), ("G5", 2),
           ("A5", 1), ("B5", 1), ("C6", 2), ("E5", 2), ("A5", 2),
           ("G5", 1), ("F#5", 1), ("E5", 1), ("G5", 1), ("C6", 2), ("B5", 2),
           ("A5", 2), ("D6", 2), ("B5", 1), ("A5", 1), ("F#5", 2), ("D#5", 4), ("F#5", 2), ("B5", 2)]
    play_melody(tr, 0, beat, mel, wave_="square", vol=0.12, duty=0.25, decay=1.0, vib=0.008)
    tr.save("jefe", length, fade_tail=1)


# --- Victoria: jingle corto (no se repite) -----------------------------------
def victoria():
    beat = 60 / 132
    tr = Track(6)
    notes = [("C5", 1 / 3), ("E5", 1 / 3), ("G5", 1 / 3), ("C6", 1), ("G5", 0.5), ("C6", 2.5)]
    play_melody(tr, 0, beat, notes, wave_="square", vol=0.16, duty=0.25, decay=0.8)
    play_melody(tr, 0, beat, [("E4", 1), ("G4", 1), ("E4", 0.5), ("G4", 3)], wave_="square", vol=0.08, duty=0.5, decay=1)
    for n, t in [("C3", 0), ("G2", beat), ("C3", 2 * beat)]:
        tr.tone(t, beat * (0.9 if t < 2 * beat else 2.5), freq(n), "tri", 0.3, decay=1.2)
    tr.snare(beat, 0.12)
    tr.snare(2 * beat, 0.16)
    tr.noise(2 * beat, 1.2, 0.05, decay=3, period=2)
    tr.save("victoria", 5.0)


if __name__ == "__main__":
    bosque()
    cuevas()
    jefe()
    victoria()
