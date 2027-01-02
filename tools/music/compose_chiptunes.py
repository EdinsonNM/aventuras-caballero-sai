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

# --- Nivel 4: Castillo de Morgrath (órgano oscuro, marcha) --------------------
def castillo():
    bpm = 108
    beat = 60 / bpm
    bar = 4 * beat
    prog = [("D", "m"), ("D", "m"), ("A#", "M"), ("A", "M"),
            ("G", "m"), ("D", "m"), ("E", "dim"), ("A", "M"),
            ("D", "m"), ("F", "M"), ("G", "m"), ("A", "M"),
            ("A#", "M"), ("G", "m"), ("A", "M"), ("A", "M")]
    length = len(prog) * bar
    tr = Track(length + 3)
    for b, (root, kind) in enumerate(prog):
        t0 = b * bar
        # Órgano: acorde sostenido (cuadradas finas) + bajo de marcha.
        for f in chord_notes(root, kind, 3):
            tr.tone(t0, bar * 0.98, f, "square", 0.035, duty=0.25, decay=0.3, vib=0.004)
        lo = chord_notes(root, kind, 2)
        for k in range(4):
            tr.tone(t0 + k * beat, beat * 0.55, lo[0] / 2 if k % 2 == 0 else lo[2] / 2, "tri", 0.26, decay=4)
        tr.kick(t0, 0.4)
        tr.kick(t0 + 2 * beat, 0.3)
        tr.snare(t0 + 3 * beat + beat / 2, 0.08)
        for k in range(4):
            tr.hat(t0 + k * beat + beat / 2, 0.04)
        # Campana lejana cada dos compases.
        if b % 2 == 0:
            tr.tone(t0, 2.5, freq("D6") if b % 4 == 0 else freq("A5"), "tri", 0.05, decay=1.6)
    mel = [("-", 4), ("-", 4),
           ("D5", 1), ("F5", 1), ("A5", 2), ("G5", 1), ("F5", 1), ("E5", 2),
           ("D5", 1.5), ("E5", 0.5), ("F5", 1), ("G5", 1), ("A5", 3), ("C#5", 1),
           ("D5", 1), ("F5", 1), ("A5", 1), ("D6", 1), ("C6", 2), ("A#5", 2),
           ("A5", 1), ("G5", 1), ("F5", 1), ("E5", 1), ("C#5", 2), ("E5", 2),
           ("F5", 2), ("A5", 2), ("G5", 1), ("F5", 1), ("E5", 1), ("D5", 1),
           ("A#4", 2), ("D5", 1), ("F5", 1), ("A5", 4),
           ("A#5", 1), ("A5", 1), ("G5", 1), ("F5", 1), ("E5", 2), ("C#5", 2), ("E5", 2), ("A5", 2)]
    play_melody(tr, 0, beat, mel, wave_="square", vol=0.1, duty=0.25, decay=0.7, vib=0.01)
    tr.echo(beat * 0.75, 0.25)
    tr.save("castillo_morgrath", length, fade_tail=1.5)


# --- Jefe final: Morgrath (rápida, coro de cuadradas, campanas) --------------
def jefe_final():
    bpm = 168
    beat = 60 / bpm
    bar = 4 * beat
    prog = [("D", "m"), ("A#", "M"), ("C", "M"), ("A", "M"),
            ("D", "m"), ("A#", "M"), ("G", "m"), ("A", "M"),
            ("F", "M"), ("C", "M"), ("D", "m"), ("A#", "M"),
            ("G", "m"), ("E", "dim"), ("A", "M"), ("A", "M")]
    length = len(prog) * bar
    tr = Track(length + 2)
    for b, (root, kind) in enumerate(prog):
        t0 = b * bar
        lo = chord_notes(root, kind, 2)
        for k in range(16):
            f = lo[0] if k % 8 not in (6, 7) else lo[1]
            tr.tone(t0 + k * beat / 4, beat / 4 * 0.85, f / 2, "tri", 0.22, decay=10)
        for f in chord_notes(root, kind, 4):
            tr.tone(t0, bar * 0.95, f, "square", 0.03, duty=0.5, decay=0.6, vib=0.006)
        for k in range(4):
            tr.kick(t0 + k * beat, 0.42)
            if k % 2 == 1:
                tr.snare(t0 + k * beat, 0.2)
        for k in range(8):
            tr.hat(t0 + k * beat / 2 + beat / 4, 0.05)
        if b % 4 == 0:
            tr.noise(t0, 1.0, 0.07, decay=3, period=3)  # platillo
    mel = [("D5", 1), ("F5", 1), ("A5", 1), ("D6", 1), ("C#6", 2), ("A5", 2),
           ("A#5", 1), ("A5", 1), ("G5", 1), ("F5", 1), ("E5", 4),
           ("D5", 1), ("F5", 1), ("A5", 1), ("D6", 1), ("E6", 2), ("F6", 2),
           ("E6", 1), ("D6", 1), ("C#6", 1), ("A5", 1), ("E5", 4),
           ("F5", 2), ("A5", 2), ("C6", 2), ("A5", 2),
           ("D6", 1.5), ("C6", 0.5), ("A#5", 2), ("A5", 4),
           ("G5", 1), ("A#5", 1), ("D6", 2), ("C#6", 1), ("E6", 1), ("A6", 2),
           ("G6", 1), ("F6", 1), ("E6", 1), ("C#6", 1), ("A5", 4)]
    play_melody(tr, 0, beat, mel, wave_="square", vol=0.11, duty=0.25, decay=0.9, vib=0.01)
    tr.save("jefe_final", length, fade_tail=1)


# --- Final y créditos: luz que vuelve (mayor, tranquila) ---------------------
def final():
    bpm = 92
    beat = 60 / bpm
    bar = 4 * beat
    prog = [("C", "M"), ("G", "M"), ("A", "m"), ("F", "M"),
            ("C", "M"), ("G", "M"), ("F", "M"), ("G", "M"),
            ("A", "m"), ("F", "M"), ("C", "M"), ("G", "M"),
            ("F", "M"), ("G", "M"), ("C", "M"), ("C", "M")]
    length = len(prog) * bar
    tr = Track(length + 4)
    for b, (root, kind) in enumerate(prog):
        t0 = b * bar
        ch = chord_notes(root, kind, 4)
        for k in range(8):
            tr.tone(t0 + k * beat / 2, beat / 2 * 0.9, ch[[0, 1, 2, 1][k % 4]], "square", 0.04, duty=0.125, decay=5)
        lo = chord_notes(root, kind, 2)
        tr.tone(t0, beat * 1.8, lo[0], "tri", 0.25, decay=1.2)
        tr.tone(t0 + 2 * beat, beat * 1.8, lo[2], "tri", 0.2, decay=1.2)
        tr.hat(t0 + beat, 0.03)
        tr.hat(t0 + 3 * beat, 0.03)
    mel = [("E5", 2), ("G5", 1), ("C6", 1), ("B5", 2), ("G5", 2),
           ("A5", 2), ("C6", 1), ("E6", 1), ("D6", 3), ("C6", 1),
           ("E5", 2), ("G5", 1), ("C6", 1), ("D6", 2), ("B5", 2),
           ("A5", 1), ("C6", 1), ("B5", 1), ("A5", 1), ("G5", 4),
           ("A5", 2), ("C6", 2), ("E6", 2), ("C6", 2),
           ("F5", 2), ("A5", 1), ("C6", 1), ("B5", 4),
           ("A5", 1), ("B5", 1), ("C6", 2), ("D6", 2), ("G5", 2),
           ("F5", 1), ("G5", 1), ("B5", 1), ("D6", 1), ("C6", 4)]
    play_melody(tr, 0, beat, mel, wave_="square", vol=0.12, duty=0.25, decay=0.6, vib=0.012)
    tr.echo(beat / 2, 0.3)
    tr.save("final", length, fade_tail=2)


# --- Camino al Castillo: cabalgata heroica (galope de tresillos) -------------
def cabalgata():
    bpm = 138
    beat = 60 / bpm
    bar = 4 * beat
    prog = [("A", "m"), ("F", "M"), ("G", "M"), ("A", "m"),
            ("A", "m"), ("F", "M"), ("G", "M"), ("E", "M"),
            ("C", "M"), ("G", "M"), ("A", "m"), ("F", "M"),
            ("D", "m"), ("A", "m"), ("E", "M"), ("E", "M")]
    length = len(prog) * bar
    tr = Track(length + 2)
    for b, (root, kind) in enumerate(prog):
        t0 = b * bar
        lo = chord_notes(root, kind, 2)
        for k in range(4):
            t = t0 + k * beat
            # Bajo al galope: corta, corta, larga.
            for off, d, v in ((0, 0.45, 0.26), (0.5, 0.22, 0.18), (0.75, 0.22, 0.2)):
                tr.tone(t + off * beat, d * beat, (lo[0] if k % 2 == 0 else lo[2]) / 2, "tri", v, decay=7)
            tr.kick(t, 0.36)
            tr.hat(t + beat / 2, 0.05)
            tr.hat(t + beat * 0.75, 0.035)
            if k % 2 == 1:
                tr.snare(t, 0.15)
        for f in chord_notes(root, kind, 4):
            tr.tone(t0, bar * 0.95, f, "square", 0.022, duty=0.5, decay=0.7)
    mel = [("A4", 1), ("C5", 0.5), ("D5", 0.5), ("E5", 2), ("F5", 1), ("E5", 0.5), ("D5", 0.5), ("C5", 2),
           ("D5", 1), ("E5", 0.5), ("D5", 0.5), ("B4", 1), ("G4", 1), ("A4", 4),
           ("A4", 1), ("C5", 0.5), ("D5", 0.5), ("E5", 2), ("A5", 1), ("G5", 0.5), ("F5", 0.5), ("E5", 2),
           ("D5", 1), ("E5", 0.5), ("F5", 0.5), ("G5", 1), ("D5", 1), ("E5", 4),
           ("G5", 1.5), ("E5", 0.5), ("C5", 1), ("E5", 1), ("D5", 1.5), ("B4", 0.5), ("G4", 1), ("B4", 1),
           ("C5", 1.5), ("D5", 0.5), ("E5", 1), ("A5", 1), ("F5", 2), ("C5", 2),
           ("D5", 1), ("F5", 1), ("A5", 1), ("F5", 1), ("E5", 1), ("C5", 1), ("A4", 2),
           ("B4", 1), ("E5", 1), ("G#5", 1), ("B5", 1), ("E5", 4)]
    play_melody(tr, 0, beat, mel, wave_="square", vol=0.12, duty=0.25, decay=1.0, vib=0.008)
    tr.save("cabalgata", length, fade_tail=1)


# --- Nivel 5: Pradera Dorada (alegre y viajera, con un tono de peligro) ------
def pradera_dorada():
    bpm = 116
    beat = 60 / bpm
    bar = 4 * beat
    prog = [("D", "M"), ("A", "M"), ("B", "m"), ("G", "M"),
            ("D", "M"), ("G", "M"), ("E", "m"), ("A", "M"),
            ("B", "m"), ("G", "M"), ("D", "M"), ("A", "M"),
            ("G", "M"), ("B", "m"), ("E", "m"), ("A", "M")]
    length = len(prog) * bar
    tr = Track(length + 2)
    for b, (root, kind) in enumerate(prog):
        t0 = b * bar
        lo = chord_notes(root, kind, 2)
        mid = chord_notes(root, kind, 4)
        for k in range(4):
            t = t0 + k * beat
            tr.tone(t, beat * 0.8, lo[0] if k % 2 == 0 else lo[2], "tri", 0.26, decay=4)
            if k % 2 == 0:
                tr.kick(t, 0.32)
            else:
                tr.snare(t, 0.1)
            tr.hat(t + beat / 2, 0.045)
        # Arpegio como las aspas de un molino: da vueltas sin parar.
        for k, i in enumerate((0, 1, 2, 1, 0, 1, 2, 1)):
            tr.tone(t0 + k * beat / 2, beat * 0.42, mid[i], "square", 0.045, duty=0.25, decay=5)
    mel = [("F#5", 1.5), ("E5", 0.5), ("D5", 1), ("A4", 1), ("C#5", 1.5), ("D5", 0.5), ("E5", 2),
           ("D5", 1), ("F#5", 1), ("B5", 1.5), ("A5", 0.5), ("G5", 2), ("D5", 2),
           ("F#5", 1.5), ("G5", 0.5), ("A5", 1), ("F#5", 1), ("G5", 1), ("B5", 1), ("A5", 1), ("G5", 1),
           ("E5", 1.5), ("F#5", 0.5), ("G5", 1), ("B4", 1), ("A4", 3), ("-", 1),
           ("B4", 1), ("D5", 1), ("F#5", 2), ("G5", 1), ("F#5", 0.5), ("E5", 0.5), ("D5", 2),
           ("A5", 1.5), ("G5", 0.5), ("F#5", 1), ("D5", 1), ("E5", 2), ("C#5", 2),
           ("D5", 1), ("G5", 1), ("B5", 2), ("F#5", 1), ("D5", 1), ("B4", 2),
           ("E5", 1), ("G5", 1), ("F#5", 1), ("E5", 1), ("C#5", 2), ("A4", 2)]
    play_melody(tr, 0, beat, mel, wave_="square", vol=0.12, duty=0.5, decay=1.2, vib=0.007)
    tr.save("pradera_dorada", length, fade_tail=1)


# --- Robot Gigante: marcha mecánica, bajo de máquina y golpes de metal --------
def robot_gigante():
    bpm = 152
    beat = 60 / bpm
    bar = 4 * beat
    prog = [("E", "m"), ("E", "m"), ("G", "M"), ("F", "M"),
            ("E", "m"), ("E", "m"), ("C", "M"), ("B", "M"),
            ("A", "m"), ("C", "M"), ("E", "m"), ("G", "M"),
            ("A", "m"), ("F", "M"), ("B", "M"), ("B", "M")]
    length = len(prog) * bar
    tr = Track(length + 2)
    riff = [0, 0, 2, 0, 0, 1, 0, 2, 0, 0, 2, 0, 1, 0, 2, 1]
    for b, (root, kind) in enumerate(prog):
        t0 = b * bar
        lo = chord_notes(root, kind, 2)
        for k, n in enumerate(riff):
            tr.tone(t0 + k * beat / 4, beat / 4 * 0.7, lo[n] / 2, "tri", 0.26, decay=9)
            tr.tone(t0 + k * beat / 4, beat / 4 * 0.45, lo[n], "square", 0.035, duty=0.125, decay=20)
        for f in chord_notes(root, kind, 4):  # pistones a contratiempo
            for k in (0.5, 1.5, 2.5, 3.5):
                tr.tone(t0 + k * beat, beat * 0.3, f, "square", 0.035, duty=0.25, decay=9)
        for k in range(4):
            tr.kick(t0 + k * beat, 0.42)
            if k % 2:
                tr.snare(t0 + k * beat, 0.18)
        for k in (0.75, 2.75):  # yunque
            tr.tone(t0 + k * beat, 0.12, 1244, "square", 0.05, duty=0.3, decay=22)
            tr.tone(t0 + k * beat, 0.12, 1873, "square", 0.03, duty=0.3, decay=26)
        for k in range(8):
            tr.hat(t0 + k * beat / 2 + beat / 4, 0.045)
    mel = [("E5", 1.5), ("E5", 0.5), ("G5", 1), ("E5", 1), ("B5", 2), ("A5", 1), ("G5", 1),
           ("D5", 1), ("G5", 1), ("B5", 1), ("D6", 1), ("C6", 2), ("A5", 2),
           ("E5", 1.5), ("E5", 0.5), ("G5", 1), ("E5", 1), ("E6", 2), ("D6", 1), ("B5", 1),
           ("C6", 1), ("B5", 1), ("G5", 1), ("E5", 1), ("D#5", 2), ("F#5", 2),
           ("A5", 1), ("C6", 1), ("E6", 2), ("G5", 1), ("C6", 1), ("E6", 2),
           ("B5", 1.5), ("A5", 0.5), ("G5", 1), ("E5", 1), ("D5", 2), ("G5", 2),
           ("A5", 1), ("B5", 1), ("C6", 1), ("E6", 1), ("F6", 2), ("C6", 2),
           ("B5", 1), ("D#6", 1), ("F#6", 2), ("B5", 4)]
    play_melody(tr, 0, beat, mel, wave_="square", vol=0.11, duty=0.25, decay=1.1, vib=0.01)
    tr.save("robot_gigante", length, fade_tail=1)



# --- Nivel 6: Pueblo de los Tejados (paso ligero, de tejado en tejado) --------
def pueblo_tejados():
    bpm = 132
    beat = 60 / bpm
    bar = 4 * beat
    prog = [("A", "m"), ("G", "M"), ("F", "M"), ("E", "M"),
            ("A", "m"), ("C", "M"), ("D", "m"), ("E", "M"),
            ("F", "M"), ("G", "M"), ("C", "M"), ("A", "m"),
            ("D", "m"), ("F", "M"), ("E", "M"), ("E", "M")]
    length = len(prog) * bar
    tr = Track(length + 2)
    for b, (root, kind) in enumerate(prog):
        t0 = b * bar
        lo = chord_notes(root, kind, 2)
        mid = chord_notes(root, kind, 4)
        for k, i in enumerate((0, 2, 1, 2)):  # bajo a saltitos
            tr.tone(t0 + k * beat, beat * 0.45, lo[i], "tri", 0.28, decay=6)
            for f in mid:  # acorde corto a contratiempo
                tr.tone(t0 + (k + 0.5) * beat, beat * 0.22, f, "square", 0.03, duty=0.25, decay=12)
            tr.hat(t0 + (k + 0.5) * beat, 0.05)
        tr.kick(t0, 0.32)
        tr.kick(t0 + 2 * beat, 0.32)
        tr.snare(t0 + beat, 0.09)
        tr.snare(t0 + 3 * beat, 0.09)
        if b % 4 == 0:  # campana de la torre
            tr.tone(t0, 1.6, freq("E6"), "sine", 0.07, decay=2.2)
            tr.tone(t0, 1.2, freq("B6"), "sine", 0.03, decay=3.0)
    mel = [("A4", 0.5), ("C5", 0.5), ("E5", 1), ("A5", 1), ("E5", 1), ("G5", 1.5), ("D5", 0.5), ("B4", 2),
           ("C5", 0.5), ("F5", 0.5), ("A5", 1), ("C6", 1), ("A5", 1), ("G#5", 1.5), ("E5", 0.5), ("B4", 2),
           ("A4", 0.5), ("C5", 0.5), ("E5", 1), ("A5", 1), ("C6", 1), ("B5", 1), ("G5", 1), ("E5", 2),
           ("F5", 1), ("A5", 0.5), ("G5", 0.5), ("F5", 1), ("D5", 1), ("E5", 3), ("-", 1),
           ("A5", 1.5), ("G5", 0.5), ("F5", 1), ("C5", 1), ("B5", 1.5), ("A5", 0.5), ("G5", 1), ("D5", 1),
           ("C6", 1), ("G5", 1), ("E5", 1), ("G5", 1), ("A5", 2), ("E5", 2),
           ("F5", 0.5), ("E5", 0.5), ("D5", 1), ("F5", 1), ("A5", 1), ("C6", 1), ("A5", 1), ("F5", 2),
           ("E5", 1), ("G#5", 1), ("B5", 1), ("D6", 1), ("B5", 1), ("G#5", 1), ("E5", 2)]
    play_melody(tr, 0, beat, mel, wave_="square", vol=0.11, duty=0.25, decay=2.0, vib=0.006)
    tr.save("pueblo_tejados", length, fade_tail=1)


# --- Nivel 7: Techos de la Tormenta (carrera bajo la lluvia) ------------------
def techos_tormenta():
    bpm = 144
    beat = 60 / bpm
    bar = 4 * beat
    prog = [("D", "m"), ("D", "m"), ("A#", "M"), ("C", "M"),
            ("D", "m"), ("F", "M"), ("G", "m"), ("A", "M"),
            ("A#", "M"), ("C", "M"), ("D", "m"), ("F", "M"),
            ("G", "m"), ("A#", "M"), ("A", "M"), ("A", "M")]
    length = len(prog) * bar
    tr = Track(length + 2)
    for b, (root, kind) in enumerate(prog):
        t0 = b * bar
        lo = chord_notes(root, kind, 2)
        mid = chord_notes(root, kind, 4)
        for k in range(8):  # bajo que corre
            tr.tone(t0 + k * beat / 2, beat * 0.4, lo[(0, 0, 2, 0, 1, 0, 2, 1)[k]], "tri", 0.27, decay=7)
            tr.hat(t0 + k * beat / 2 + beat / 4, 0.04)
        for k in range(16):  # gotas de lluvia
            tr.tone(t0 + k * beat / 4, beat * 0.16, mid[(0, 1, 2, 1)[k % 4]] * (2 if k % 8 > 3 else 1), "square", 0.032, duty=0.125, decay=16)
        tr.kick(t0, 0.36)
        tr.kick(t0 + 2 * beat, 0.36)
        tr.kick(t0 + 2.5 * beat, 0.26)
        tr.snare(t0 + beat, 0.13)
        tr.snare(t0 + 3 * beat, 0.13)
        if b % 8 == 7:  # trueno lejano
            tr.noise(t0 + 2 * beat, 1.4, 0.16, decay=2.6, period=30)
    mel = [("D5", 1), ("F5", 0.5), ("A5", 1.5), ("G5", 0.5), ("F5", 0.5), ("E5", 1), ("F5", 1), ("D5", 2),
           ("D5", 0.5), ("F5", 0.5), ("A#5", 2), ("A5", 1), ("G5", 1.5), ("E5", 0.5), ("C5", 2),
           ("D5", 1), ("F5", 0.5), ("A5", 1.5), ("D6", 1), ("C6", 1.5), ("A5", 0.5), ("F5", 2),
           ("G5", 1), ("A#5", 1), ("D6", 1), ("A#5", 1), ("C#6", 1.5), ("A5", 0.5), ("E5", 2),
           ("F5", 1), ("A#5", 1), ("D6", 2), ("E5", 1), ("G5", 1), ("C6", 2),
           ("A5", 0.5), ("D6", 0.5), ("F6", 1), ("E6", 0.5), ("D6", 1.5), ("C6", 1), ("A5", 1), ("F5", 2),
           ("G5", 1), ("A5", 0.5), ("A#5", 1.5), ("G5", 1), ("D6", 1), ("C6", 0.5), ("A#5", 0.5), ("G5", 2),
           ("A5", 1.5), ("C#6", 0.5), ("E6", 2), ("A5", 3), ("-", 1)]
    play_melody(tr, 0, beat, mel, wave_="square", vol=0.11, duty=0.25, decay=1.6, vib=0.008)
    tr.save("techos_tormenta", length, fade_tail=1)


# --- Dragón Mecánico: persecución, con rugidos graves -------------------------
def dragon_mecanico():
    bpm = 168
    beat = 60 / bpm
    bar = 4 * beat
    prog = [("C", "m"), ("C", "m"), ("G#", "M"), ("G", "M"),
            ("C", "m"), ("C", "m"), ("F", "m"), ("G", "M"),
            ("G#", "M"), ("A#", "M"), ("C", "m"), ("D#", "M"),
            ("F", "m"), ("C#", "M"), ("G", "M"), ("G", "M")]
    length = len(prog) * bar
    tr = Track(length + 2)
    riff = [0, 0, 0, 1, 0, 0, 2, 0, 0, 0, 0, 1, 2, 1, 0, 2]
    for b, (root, kind) in enumerate(prog):
        t0 = b * bar
        lo = chord_notes(root, kind, 2)
        mid = chord_notes(root, kind, 4)
        for k, n in enumerate(riff):
            tr.tone(t0 + k * beat / 4, beat / 4 * 0.8, lo[n], "tri", 0.24, decay=8)
            tr.tone(t0 + k * beat / 4, beat / 4 * 0.5, lo[n] * 2, "square", 0.03, duty=0.125, decay=18)
        for f in mid:
            for k in (0, 1.5, 3):
                tr.tone(t0 + k * beat, beat * 0.5, f, "square", 0.035, duty=0.25, decay=5)
        for k in range(4):
            tr.kick(t0 + k * beat, 0.42)
            tr.hat(t0 + (k + 0.5) * beat, 0.05)
            if k % 2:
                tr.snare(t0 + k * beat, 0.19)
        if b % 4 == 3:
            for k in range(4):
                tr.snare(t0 + (3 + k / 4) * beat, 0.12)
    mel = [("C5", 0.5), ("D#5", 0.5), ("G5", 1), ("C6", 1), ("G5", 1), ("G#5", 1), ("G5", 1), ("D#5", 2),
           ("C6", 1), ("D#6", 1), ("C6", 1), ("G#5", 1), ("B5", 2), ("G5", 2),
           ("C5", 0.5), ("D#5", 0.5), ("G5", 1), ("C6", 1), ("D#6", 1), ("D6", 1), ("C6", 1), ("G5", 2),
           ("G#5", 1), ("C6", 1), ("F6", 1), ("C6", 1), ("D6", 2), ("B5", 2),
           ("D#6", 1.5), ("C6", 0.5), ("G#5", 2), ("F6", 1.5), ("D6", 0.5), ("A#5", 2),
           ("G6", 1), ("D#6", 1), ("C6", 1), ("G5", 1), ("A#5", 1), ("G5", 1), ("D#6", 2),
           ("F6", 1), ("C6", 1), ("G#5", 2), ("F6", 1), ("C#6", 1), ("G#5", 2),
           ("B5", 0.5), ("D6", 0.5), ("G6", 3), ("F6", 1), ("D6", 1), ("B5", 2)]
    play_melody(tr, 0, beat, mel, wave_="square", vol=0.11, duty=0.25, decay=1.3, vib=0.012)
    tr.save("dragon_mecanico", length, fade_tail=1)


# --- Bajada a la Fábrica: flota como un vals y por debajo late la máquina -----
def bajada_fabrica():
    bpm = 150
    beat = 60 / bpm
    bar = 3 * beat
    prog = [("G", "M"), ("D", "M"), ("E", "m"), ("C", "M"), ("G", "M"), ("B", "m"), ("C", "M"), ("D", "M"),
            ("E", "m"), ("B", "m"), ("C", "M"), ("G", "M"), ("A", "m"), ("E", "m"), ("D", "M"), ("D", "M"),
            ("E", "m"), ("E", "m"), ("C", "M"), ("D", "M"), ("E", "m"), ("G", "M"), ("A", "m"), ("B", "M")]
    length = len(prog) * bar
    tr = Track(length + 2)
    for b, (root, kind) in enumerate(prog):
        t0 = b * bar
        lo = chord_notes(root, kind, 2)
        mid = chord_notes(root, kind, 4)
        tr.tone(t0, beat * 0.9, lo[0], "tri", 0.3, decay=4)
        tr.tone(t0 + 2.5 * beat, beat * 0.4, lo[2], "tri", 0.2, decay=7)
        tr.kick(t0, 0.3)
        for k in (1, 2):
            tr.hat(t0 + k * beat, 0.05)
            for f in mid:
                tr.tone(t0 + k * beat, beat * 0.5, f, "square", 0.03, duty=0.25, decay=7)
        for k in range(6):  # arpegio que baja
            tr.tone(t0 + k * beat / 2, beat * 0.3, mid[2 - k % 3] * (2 if k < 3 else 1), "square", 0.028, duty=0.125, decay=12)
        if b >= 8:  # martillos de la fábrica
            tr.tone(t0 + 1.5 * beat, 0.05, 1320, "square", 0.03, duty=0.125, decay=45)
            tr.noise(t0 + 2 * beat, 0.07, 0.1, decay=45, period=4)
        if b >= 16:
            tr.snare(t0 + beat, 0.11)
            tr.kick(t0 + 1.5 * beat, 0.26)
    mel = [("B5", 2), ("G5", 1), ("A5", 2), ("F#5", 1), ("G5", 1), ("B5", 1), ("E5", 1), ("G5", 3),
           ("D5", 1), ("G5", 1), ("B5", 1), ("D6", 2), ("B5", 1), ("C6", 1), ("B5", 1), ("G5", 1), ("A5", 3),
           ("G5", 2), ("E5", 1), ("F#5", 2), ("D5", 1), ("E5", 1), ("G5", 1), ("C6", 1), ("B5", 3),
           ("A5", 1), ("C6", 1), ("E6", 1), ("B5", 2), ("G5", 1), ("F#5", 3), ("A5", 2), ("-", 1),
           ("E5", 0.5), ("G5", 0.5), ("B5", 1), ("E6", 1), ("D6", 1), ("B5", 2), ("C6", 1), ("G5", 1), ("E5", 1), ("F#5", 1), ("A5", 2),
           ("E6", 1), ("D6", 1), ("B5", 1), ("D6", 2), ("G5", 1), ("C6", 1), ("A5", 1), ("E5", 1), ("D#5", 1), ("F#5", 1), ("B5", 1)]
    play_melody(tr, 0, beat, mel, wave_="square", vol=0.11, duty=0.25, decay=1.3, vib=0.01)
    tr.save("bajada_fabrica", length, fade_tail=1)


if __name__ == "__main__":
    bosque()
    cuevas()
    jefe()
    victoria()
    castillo()
    jefe_final()
    final()
    cabalgata()
    pradera_dorada()
    robot_gigante()
    pueblo_tejados()
    techos_tormenta()
    dragon_mecanico()
    bajada_fabrica()
