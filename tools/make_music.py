"""Генератор чіптюн-музики (зациклені треки).  Запуск:  python tools/make_music.py

Кожен трек: 8 тактів по 4 долі. Акорди задаються списком, мелодія — «мотивами»
(номери нот акорду), бас і барабани генеруються за шаблоном.
Файли: assets/music/<назва>.wav (у грі вони грають по колу).
"""
import math
import os
import random
import struct
import wave

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "music")
RATE = 22050
NOTE = {"C": 0, "C#": 1, "Db": 1, "D": 2, "D#": 3, "Eb": 3, "E": 4, "F": 5, "F#": 6, "Gb": 6,
        "G": 7, "G#": 8, "Ab": 8, "A": 9, "A#": 10, "Bb": 10, "B": 11}


def freq(midi):
    return 440.0 * 2 ** ((midi - 69) / 12)


def chord(name, octave=4):
    """'Am' -> [A, C, E] у MIDI; 'G' -> мажор; '7' не підтримується (тримаємо просто)."""
    minor = name.endswith("m")
    root = NOTE[name[:-1] if minor else name] + 12 * (octave + 1)
    return [root, root + (3 if minor else 4), root + 7, root + 12]


def osc(shape, f, n, duty=0.5, vol=1.0, decay=3.0, phase0=0.0):
    out = []
    ph = phase0
    for i in range(n):
        t = i / RATE
        ph += f / RATE
        if shape == "square":
            s = 1.0 if (ph % 1) < duty else -1.0
        elif shape == "tri":
            s = 4 * abs((ph % 1) - 0.5) - 1
        else:
            s = random.uniform(-1, 1)
        env = math.exp(-t * decay)
        attack = min(1.0, i / 60)
        out.append(s * env * attack * vol)
    return out


def add(buf, start, samples):
    for i, s in enumerate(samples):
        j = start + i
        if j < len(buf):
            buf[j] += s


def track(name, bpm, chords, motifs, seed, lead_oct=5, bass="octave", drums="rock", lead_duty=0.25,
          lead_vol=0.16, swing=0.0, arp=False):
    random.seed(seed)
    beat = 60.0 / bpm
    step = beat / 2                      # восьма нота
    bars = 8
    total = int(RATE * beat * 4 * bars)
    buf = [0.0] * total
    n_step = int(RATE * step)

    for bar in range(bars):
        ch = chord(chords[bar % len(chords)], lead_oct)
        bass_root = chord(chords[bar % len(chords)], 2)[0]
        motif = motifs[bar % len(motifs)]
        for s in range(8):
            t0 = int(RATE * (bar * 4 * beat + s * step + (swing * step if s % 2 else 0)))
            # мелодія
            idx = motif[s]
            if idx is not None:
                note = ch[idx % 4] + (12 if idx >= 4 else 0)
                add(buf, t0, osc("square", freq(note), int(n_step * 0.95), lead_duty, lead_vol, 4.0))
            # арпеджіо-підкладка (тихо, 16-ті)
            if arp:
                for k in range(2):
                    note = ch[(s * 2 + k) % 3] - 12
                    add(buf, t0 + k * n_step // 2, osc("square", freq(note), n_step // 2, 0.5, 0.05, 10.0))
            # бас
            if bass == "octave":
                note = bass_root + (12 if s % 2 else 0)
                add(buf, t0, osc("tri", freq(note), int(n_step * 0.9), vol=0.32, decay=2.0))
            elif bass == "pulse":
                for k in range(2):
                    add(buf, t0 + k * n_step // 2, osc("tri", freq(bass_root), n_step // 2, vol=0.32, decay=4.0))
            elif bass == "slow" and s % 4 == 0:
                add(buf, t0, osc("tri", freq(bass_root), n_step * 4, vol=0.3, decay=0.6))
            # барабани
            if drums == "none":
                continue
            if s in (0, 4) or (drums == "boss" and s in (3, 6)):
                kick = []
                for i in range(int(RATE * 0.12)):
                    tt = i / RATE
                    kick.append(math.sin(2 * math.pi * (150 - 900 * tt) * tt) * math.exp(-tt * 25) * 0.55)
                add(buf, t0, kick)
            if s in (2, 6) and drums != "soft":
                add(buf, t0, osc("noise", 0, int(RATE * 0.1), vol=0.22, decay=28))
            if drums in ("rock", "boss") or (drums == "soft" and s % 2 == 0):
                add(buf, t0, osc("noise", 0, int(RATE * 0.03), vol=0.07, decay=90))

    # м'яке обмеження гучності
    peak = max(abs(s) for s in buf) or 1.0
    k = 0.85 / max(peak, 0.85)
    os.makedirs(ROOT, exist_ok=True)
    with wave.open(os.path.join(ROOT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s * k)) * 32767)) for s in buf))
    print(f"{name}: {total / RATE:.1f} c")


_ = None
# Меню й сценки: спокійно, задумливо
track("menu", 84, ["Am", "F", "C", "G"], [
    [0, _, 1, _, 2, _, 1, _], [0, _, 2, _, 3, _, 2, _], [2, _, 1, _, 0, _, 1, _], [1, _, 2, _, 1, _, _, _],
    [0, _, 1, _, 2, _, 4, _], [3, _, 2, _, 1, _, 2, _], [2, _, 3, _, 2, _, 1, _], [0, _, _, _, 1, _, _, _],
], 1, bass="slow", drums="soft", lead_vol=0.12, arp=True)

# Звалище: бадьоро
track("junk", 120, ["Em", "C", "G", "D"], [
    [0, _, 2, 1, 0, _, 2, 3], [2, _, 1, _, 0, 1, 2, _], [3, 2, 1, _, 2, _, 0, _], [1, _, 2, _, 3, _, 4, _],
    [0, _, 2, 1, 0, _, 2, 3], [4, _, 3, _, 2, 1, 2, _], [3, 2, 1, 2, 3, _, 4, _], [2, _, 1, _, 0, _, _, _],
], 2, bass="octave", drums="rock")

# Місто: нічне, з розгойдуванням
track("city", 108, ["Dm", "Bb", "F", "C"], [
    [0, _, _, 2, _, 1, 0, _], [2, _, 3, _, 2, _, 1, _], [1, _, _, 2, 3, _, 2, _], [3, _, 2, _, 1, _, _, _],
    [0, _, _, 2, _, 4, 3, _], [2, _, 1, _, 2, 3, 2, _], [1, 2, 3, _, 2, _, 1, _], [0, _, _, _, _, _, _, _],
], 3, bass="octave", drums="rock", swing=0.25, lead_duty=0.5, lead_vol=0.13)

# Частина 2, техно-рівні: тривожно й швидко
track("tech", 132, ["Cm", "Ab", "Eb", "Bb"], [
    [0, 0, 2, _, 1, _, 2, _], [3, _, 2, _, 1, 1, 0, _], [2, 2, 3, _, 4, _, 3, _], [2, _, 1, _, 0, _, 1, _],
    [0, 0, 2, _, 1, _, 2, 3], [4, _, 3, _, 2, 2, 1, _], [2, 3, 4, _, 3, _, 2, _], [1, _, 0, _, _, _, _, _],
], 4, bass="pulse", drums="rock", arp=True, lead_vol=0.13)

# Бій із босом
track("boss", 150, ["Am", "Am", "F", "G"], [
    [0, 0, 1, 0, 2, _, 1, _], [0, 0, 1, 0, 3, _, 2, _], [2, 2, 3, 2, 4, _, 3, _], [1, 1, 2, 1, 3, 2, 1, _],
    [0, 0, 1, 0, 2, _, 4, _], [3, 3, 2, 3, 1, _, 0, _], [2, 3, 4, 3, 2, 3, 4, _], [3, _, 2, _, 1, _, 0, _],
], 5, bass="pulse", drums="boss", lead_duty=0.125, lead_vol=0.15)
