# /// script
# requires-python = ">=3.11"
# dependencies = ["numpy==2.3.5"]
# ///
"""Makes every sound of the app, so nothing in them belongs to anybody else.

    uv run tool/sounds.py

Soft wood and water, all in D, so that two at once still fit. The names are
those of `Sound` in lib/services/sounds.dart. What he does has its moments
where his moves in lib/pet/pet.dart have them.
"""
import wave
from pathlib import Path

import numpy as np

RATE = 44100
OUT = Path(__file__).resolve().parent.parent / "assets/sounds"
rng = np.random.default_rng(7)
D5, E5, FS5, A5, B5, D6, FS6, A6 = 587.33, 659.26, 739.99, 880.0, 987.77, 1174.66, 1479.98, 1760.0


def span(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def tone(freq):
    """A sine whose pitch may change along the way."""
    return np.sin(2 * np.pi * np.cumsum(freq) / RATE)


def noise(seconds, low, high):
    n = int(seconds * RATE)
    f = np.fft.rfftfreq(n, 1 / RATE)
    s = np.fft.rfft(rng.standard_normal(n))
    s *= 1 / (1 + (low / np.maximum(f, 1)) ** 4) / (1 + (f / high) ** 4)
    x = np.fft.irfft(s, n)
    return x / np.abs(x).max()


def wood(freq, seconds=0.5, ring=1.0):
    """A marimba bar under a soft mallet."""
    t = span(seconds)
    bar = sum(
        a * np.sin(2 * np.pi * freq * m * t) * np.exp(-d * t / ring)
        for m, a, d in [(1, 1, 9), (3.93, 0.22, 26), (9.3, 0.06, 60)]
    )
    return bar * np.minimum(t / 0.002, 1) + 0.1 * noise(seconds, 500, 3000) * np.exp(-220 * t)


def blip(low, high, seconds):
    """Air through water: the pitch runs up as the bubble closes."""
    t = span(seconds)
    k = t / seconds
    return tone(low + (high - low) * k**2) * np.sin(np.pi * k) ** 1.4


def crunch(seconds=0.11):
    t = span(seconds)
    grains = np.zeros_like(t)
    for at in np.sort(rng.uniform(0, seconds * 0.7, 9)):
        grains += (t >= at) * np.exp(-170 * np.maximum(t - at, 0)) * rng.uniform(0.3, 1)
    return noise(seconds, 700, 3200) * grains


def iron(freq, seconds=0.5):
    t = span(seconds)
    parts = [(1, 0.5, 11), (2.32, 0.4, 13), (3.87, 0.3, 18), (5.41, 0.18, 26)]
    return sum(a * np.sin(2 * np.pi * freq * m * t) * np.exp(-d * t) for m, a, d in parts) + 0.3 * noise(
        seconds, 500, 3500
    ) * np.exp(-90 * t)


def squeak(low, high, seconds=0.085):
    t = span(seconds)
    k = t / seconds
    f = low + (high - low) * np.sin(np.pi * k * 0.62)
    return (tone(f) + 0.18 * tone(2 * f)) * np.sin(np.pi * k) ** 1.2


def mix(*parts):
    """Each part is (when, how loud, what)."""
    out = np.zeros(max(int(at * RATE) + len(x) for at, _, x in parts))
    for at, loud, x in parts:
        i = int(at * RATE)
        out[i : i + len(x)] += loud * x
    return out


def run(notes, gap, **how):
    return [(i * gap, 0.75 + 0.25 * i / len(notes), wood(n, **how)) for i, n in enumerate(notes)]


# How loud each is at its highest, in dB. What comes often is quiet.
SOUNDS = {
    "tap": (-17, wood(FS5, 0.12, 0.3)),
    "tick": (-27, wood(D6, 0.05, 0.12)),
    "pop": (-13, blip(330, 920, 0.085)),
    "water": (-9, mix((0.17, 1, blip(190, 560, 0.15)), (0.45, 0.85, blip(210, 610, 0.14)), (0.73, 0.9, blip(230, 720, 0.15)))),
    "food": (-13, mix((0.19, 1, crunch()), (0.54, 0.7, crunch(0.09)), (0.9, 0.5, crunch(0.08)))),
    "lift": (-15, mix((0.2, 1, iron(294)), (0.8, 0.6, iron(277)))),
    "done": (-9, mix((0.0, 0.7, wood(D5)), (0.12, 1, wood(A5, 0.7, 1.4)))),
    "record": (-7, mix(*run([D5, FS5, A5, D6], 0.095), (0.46, 0.9, wood(FS6, 1.0, 2)), (0.46, 0.6, wood(A5, 1.0, 2)))),
    "rest": (-5, mix((0.0, 0.9, wood(E5, 0.6, 1.6)), (0.2, 1, wood(B5, 0.9, 2)), (0.62, 0.8, wood(E5, 0.6, 1.6)), (0.82, 0.9, wood(B5, 1.0, 2)))),
    "party": (
        -6,
        mix(
            *run([D5, E5, FS5, A5, B5, D6], 0.075),
            *[(0.56, 0.7, wood(n, 1.5, 2.6)) for n in (D5, A5, FS6)],
            *[(0.86 + 0.11 * i, 0.4, wood(n, 1.0, 1.8)) for i, n in enumerate([A5, D6, A6])],
        ),
    ),
    "undo": (-16, mix((0, 1, wood(A5 / 2, 0.2, 0.5)), (0.09, 0.9, wood(E5 / 2, 0.3, 0.7)))),
    "chirp": (-15, mix((0, 1, squeak(1250, 2000)), (0.12, 0.85, squeak(1450, 2350)))),
}

OUT.mkdir(parents=True, exist_ok=True)
for name, (level, x) in SOUNDS.items():
    fade = int(0.008 * RATE)
    x[-fade:] *= np.linspace(1, 0, fade)
    x = x / np.abs(x).max() * 10 ** (level / 20)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes((x * 32767).astype("<i2").tobytes())
