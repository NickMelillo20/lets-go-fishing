"""Makes every sound effect of the game from scratch (synthesis only, no samples).

    python tools/sfx/make_sounds.py           write assets/sounds/*.wav, then check them
    python tools/sfx/make_sounds.py coin buy  only these
    python tools/sfx/make_sounds.py --sheet   also draw out/sfx/sheet_*.png (needs matplotlib)

44.1 kHz, 16-bit stereo. Musical sounds use C major pentatonic (C D E G A), so any two stack.
Ids of the uploaded files go in src/shared/Config/Sounds.luau.
"""

import sys
import wave
from pathlib import Path

import numpy as np

SR = 44100
ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets" / "sounds"
CEILING = 10 ** (-1.5 / 20)  # peak limit; the check allows -1 dBFS
LOUDNESS = -15.0  # dB, loudest 60 ms after A-weighting; the mix itself is `volume` in Sounds.luau
SOUNDS = {}
rng = np.random.default_rng(0)

NOTE = {"C": 0, "D": 2, "E": 4, "G": 7, "A": 9}


def hz(name):
    return 440 * 2 ** ((NOTE[name[0]] + 12 * (int(name[1]) + 1) - 69) / 12)


# --- building blocks (mono arrays) ---


def secs(d):
    return np.arange(int(d * SR)) / SR


def decay(d, tau, attack=0.001):
    t = secs(d)
    end = np.clip((d - t) / (d * 0.25), 0, 1)  # reaches zero: a cut tail would click
    return np.minimum(t / attack, 1) * np.exp(-t / tau) * end


def glide(a, b, d, curve=1.0):
    return a * (b / a) ** (np.linspace(0, 1, int(d * SR)) ** curve)


def sine(freq, d=None):
    f = np.full(int(d * SR), freq) if d else freq
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


def saw(freq, d=None, bright=1.2):
    """Band-limited saw: harmonics fade in level and stop below 16 kHz."""
    f = np.full(int(d * SR), freq) if d else freq
    phase = 2 * np.pi * np.cumsum(f) / SR
    out = np.zeros(len(f))
    for k in range(1, min(40, int(16000 / f.min())) + 1):
        out += np.sin(k * phase) * (k * f < 16000) / k**bright
    return out * 0.6


def noise(d):
    return rng.standard_normal(int(d * SR)) * 0.4


def band(x, lo, hi):
    """Smooth static band-pass."""
    f = np.fft.rfftfreq(len(x) * 2, 1 / SR) + 1e-9
    gain = 1 / np.sqrt(1 + (lo / f) ** 6) / np.sqrt(1 + (f / hi) ** 6)
    return np.fft.irfft(np.fft.rfft(x, len(x) * 2) * gain)[: len(x)]


def sweep(x, cutoff, q=1.2):
    """Band-pass whose center follows `cutoff` (state variable filter)."""
    out = np.empty(len(x))
    g = np.tan(np.pi * np.minimum(cutoff, 16000) / SR)
    s1 = s2 = 0.0
    k = 1 / q
    for i, (v, gi) in enumerate(zip(x.tolist(), g.tolist())):
        hp = (v - (k + gi) * s1 - s2) / (1 + gi * (gi + k))
        bp = gi * hp + s1
        lp = gi * bp + s2
        s1, s2 = gi * hp + bp, gi * bp + lp
        out[i] = bp
    return out * k


def bell(f, d=0.8, tau=0.22, ratio=3.5, index=1.6):
    """FM bell: bright strike, pure tail."""
    t = secs(d)
    mod = np.sin(2 * np.pi * f * ratio * t) * index * np.exp(-t / (tau * 0.3))
    body = np.sin(2 * np.pi * f * t + mod)
    return (body + 0.35 * np.sin(2 * np.pi * f * 2.003 * t)) * decay(d, tau) * 0.6


def mallet(f, d=0.3, tau=0.07):
    """Marimba: round and dry, no splashy pitch bend."""
    t = secs(d)
    hit = 0.45 * np.sin(2 * np.pi * f * 3.93 * t) * np.exp(-t / 0.018)
    return (np.sin(2 * np.pi * f * t) + 0.2 * np.sin(4 * np.pi * f * t) + hit) * decay(d, tau, 0.0008) * 0.8


def click(d=0.012, lo=2500, hi=9000):
    return band(noise(d), lo, hi) * decay(d, d / 4, 0.0003) * 2.5


def kick(d=0.5, top=190, low=48, tau=0.13, drive=2.5):
    """Falling thump, driven so phone speakers get its harmonics."""
    t = secs(d)
    f = low + (top - low) * np.exp(-t / 0.028)
    return np.tanh(sine(f) * drive) * decay(d, tau, 0.0008) * 0.8


def crack(d=0.25, lo=400, hi=7000, tau=0.05):
    return np.tanh(band(noise(d), lo, hi) * 3) * decay(d, tau, 0.0005) * 0.7


def pop(a=320, b=1300, d=0.06):
    return sine(glide(a, b, d, 0.7)) * decay(d, d / 3, 0.001) + pad(click(0.006), d) * 0.5


def pad(x, d):
    n = int(d * SR)
    return np.pad(x, (0, max(0, n - len(x))))[:n]


def soft(x, attack, release):
    n, a, r = len(x), int(attack * SR), int(release * SR)
    env = np.ones(n)
    env[:a] *= np.sin(np.linspace(0, np.pi / 2, a)) ** 2
    env[n - r :] *= np.cos(np.linspace(0, np.pi / 2, r)) ** 2
    return x * env


class Mix:
    def __init__(self, d):
        self.x = np.zeros((int(d * SR), 2))

    def add(self, sig, at=0.0, gain=1.0, pan=0.0):
        i = int(at * SR)
        sig = sig[: max(0, len(self.x) - i)]
        a = (pan + 1) * np.pi / 4
        self.x[i : i + len(sig), 0] += sig * gain * np.cos(a) * 1.41
        self.x[i : i + len(sig), 1] += sig * gain * np.sin(a) * 1.41
        return self

    def supersaw(self, notes, d, at=0.0, gain=0.3, attack=0.005, release=0.2, bright=1.1):
        for n in notes:
            f = hz(n)
            for cents, pan in ((-9, -0.7), (0, 0), (8, 0.7)):
                self.add(soft(saw(f * 2 ** (cents / 1200), d, bright), attack, release), at, gain / len(notes), pan)
        return self

    def arp(self, notes, step, at=0.0, gain=0.5, voice=bell, **kw):
        for i, n in enumerate(notes):
            self.add(voice(hz(n), **kw), at + i * step, gain, 0.35 * (-1) ** i)
        return self

    def sparkle(self, at, d, count, gain=0.18, octave=6):
        """Shower of tiny bells, thinning out."""
        for i in range(count):
            n = "CDEGA"[rng.integers(5)] + str(octave + int(rng.integers(2)))
            when = at + d * (i / count) ** 1.2
            self.add(bell(hz(n), 0.35, 0.07), when, gain * (1 - 0.6 * i / count), rng.uniform(-0.9, 0.9))
        return self

    def reverb(self, size=0.25, wet=0.2):
        n = int(size * 3 * SR)
        fade = np.exp(-np.arange(n) / SR / (size * 0.45))
        out = np.zeros_like(self.x)
        for c in (0, 1):
            ir = band(rng.standard_normal(n), 350, 7000) * fade
            ir[: int(0.008 * SR)] = 0  # pre-delay keeps the hit dry
            ir /= np.sqrt((ir**2).sum())
            m = len(self.x) + n
            out[:, c] = np.fft.irfft(np.fft.rfft(self.x[:, c], m) * np.fft.rfft(ir, m))[: len(self.x)]
        tail = np.clip(np.linspace(1 / 0.3, 0, len(self.x)), 0, 1)  # last 30% fades, so no tail is cut off
        self.x = (self.x + out * wet) * tail[:, None] ** 1.5
        return self


def sound(fn):
    SOUNDS[fn.__name__] = fn
    return fn


# --- UI: dry and woody, never watery ---


@sound
def ui_click():
    return Mix(0.09).add(click(0.008), 0, 0.5).add(mallet(hz("G5"), 0.09, 0.018))


@sound
def ui_open():
    m = Mix(0.3).arp(["C5", "G5"], 0.05, 0.0, 0.7, mallet, d=0.2, tau=0.05)
    return m.add(sweep(noise(0.13), glide(900, 5000, 0.13)) * soft(np.ones(int(0.13 * SR)), 0.06, 0.05), 0, 0.5)


@sound
def ui_close():
    m = Mix(0.26).arp(["G5", "C5"], 0.05, 0.0, 0.7, mallet, d=0.18, tau=0.04)
    return m.add(sweep(noise(0.11), glide(4000, 800, 0.11)) * soft(np.ones(int(0.11 * SR)), 0.01, 0.08), 0, 0.4)


@sound
def ui_deny():
    m = Mix(0.3)
    for at, n in ((0, "A3"), (0.1, "G3")):
        x = saw(hz(n), 0.13, 1.1) + saw(hz(n) * 1.03, 0.13, 1.1)
        m.add(np.tanh(x) * decay(0.13, 0.05, 0.002), at, 0.6).add(kick(0.12, 220, 90, 0.04), at, 0.5)
    return m


@sound
def count_tick():
    return Mix(0.06).add(click(0.005, 3500, 12000), 0, 0.5).add(mallet(hz("C6"), 0.06, 0.011))


@sound
def coin():
    m = Mix(0.4).add(click(0.006, 4000, 12000), 0, 0.5)
    m.add(bell(hz("A5"), 0.12, 0.05, 2.76), 0, 0.5, -0.2)
    return m.add(bell(hz("D6"), 0.35, 0.09, 2.76, 1.2), 0.055, 0.8, 0.2)


@sound
def sell():
    m = Mix(0.85).add(kick(0.12, 260, 110, 0.035), 0, 0.6).add(crack(0.09, 1800, 9000, 0.02), 0.0, 0.5)
    m.add(crack(0.07, 2500, 10000, 0.015), 0.075, 0.45)
    for i, n in enumerate(("C6", "E6", "G6")):
        m.add(bell(hz(n), 0.6, 0.17, 2.76, 1.4), 0.1 + i * 0.012, 0.4, i * 0.4 - 0.4)
    for i in range(7):  # coins falling into the drawer
        m.add(bell(rng.uniform(3200, 5200), 0.1, 0.025, 1.41, 1), 0.16 + i * 0.045, 0.16, rng.uniform(-0.7, 0.7))
    return m.reverb(0.15, 0.15)


@sound
def buy():
    m = Mix(0.65).add(kick(0.18, 280, 90, 0.05), 0, 0.7).add(pop(400, 1200), 0, 0.5)
    m.arp(["E5", "A5"], 0.07, 0.02, 0.45, mallet, d=0.25, tau=0.08)
    return m.add(bell(hz("E6"), 0.5, 0.14), 0.16, 0.5).reverb(0.15, 0.15)


@sound
def upgrade():
    m = Mix(1.0).add(kick(0.2, 240, 80, 0.06), 0, 0.6)
    m.add(sweep(noise(0.28), glide(600, 7000, 0.28), 2) * soft(np.ones(int(0.28 * SR)), 0.2, 0.05), 0, 0.5)
    m.arp(["C5", "E5", "G5", "C6"], 0.065, 0, 0.45, mallet, d=0.3, tau=0.09)
    m.supersaw(["C5", "G5", "E6"], 0.4, 0.26, 0.35, release=0.3).add(bell(hz("C6"), 0.7, 0.2), 0.26, 0.4)
    return m.sparkle(0.3, 0.35, 7).reverb(0.25, 0.2)


@sound
def afford():
    m = Mix(0.7).add(bell(hz("G5"), 0.3, 0.12, 2, 0.8), 0, 0.5, -0.2)
    return m.add(bell(hz("C6"), 0.6, 0.17, 2, 0.8), 0.1, 0.6, 0.2).reverb(0.2, 0.2)


@sound
def quest_done():
    m = Mix(1.2).add(pop(350, 1100), 0, 0.5)
    m.arp(["G5", "C6", "E6"], 0.08, 0, 0.45, d=0.5, tau=0.13)
    for n in ("G5", "C6", "G6"):
        m.add(bell(hz(n), 0.9, 0.26), 0.26, 0.32)
    return m.supersaw(["C5", "E5", "G5"], 0.4, 0.26, 0.25, release=0.3).sparkle(0.3, 0.4, 7).reverb(0.3, 0.22)


@sound
def milestone():
    m = Mix(2.0).add(kick(0.5, 200, 55, 0.13), 0, 0.7).add(crack(0.2, 600, 8000, 0.04), 0, 0.3)
    for i, chord in enumerate((["G4", "C5"], ["C5", "E5"], ["E5", "G5"])):
        m.supersaw(chord, 0.12, i * 0.12, 0.45, release=0.05)
    m.add(kick(0.6, 200, 52, 0.16), 0.38, 0.8)
    m.supersaw(["C4", "G4", "C5", "E5", "G5"], 0.9, 0.38, 0.7, release=0.7)
    m.arp(["C6", "E6", "G6", "C7"], 0.06, 0.38, 0.28)
    return m.sparkle(0.5, 0.8, 16).reverb(0.4, 0.25)


# --- Fishing ---


@sound
def cast_whoosh():
    d = 0.42
    up = np.sin(np.linspace(0, np.pi, int(d * SR))) ** 1.5
    f = 500 + 3800 * np.sin(np.linspace(0.15, np.pi * 0.9, int(d * SR))) ** 2
    m = Mix(0.5).add(sweep(noise(d), f, 1.6) * up, 0, 1.0, -0.2).add(sweep(noise(d), f * 1.6, 3) * up, 0.015, 0.5, 0.4)
    return m.add(click(0.01), 0, 0.15)  # the reel lets go


@sound
def splash():
    m = Mix(0.9).add(kick(0.15, 300, 90, 0.04, 1.5), 0, 0.5).add(crack(0.5, 500, 6500, 0.09), 0.0, 0.6, -0.3)
    m.add(band(noise(0.6), 1200, 9000) * decay(0.6, 0.14, 0.03), 0.03, 0.7, 0.3)
    for i in range(9):
        f = rng.uniform(500, 1400)
        m.add(sine(glide(f, f * 1.9, 0.05)) * decay(0.05, 0.018, 0.003), 0.08 + i * 0.045, 0.22, rng.uniform(-0.8, 0.8))
    return m.reverb(0.2, 0.15)


@sound
def bobber():
    m = Mix(0.22).add(sine(glide(780, 330, 0.05)) * decay(0.05, 0.02), 0, 0.8)
    return m.add(sine(glide(400, 980, 0.09)) * decay(0.09, 0.03, 0.004), 0.045, 0.8)


@sound
def fish_bite():
    m = Mix(0.32).add(kick(0.14, 320, 110, 0.04), 0, 0.8).add(crack(0.05, 1500, 9000, 0.012), 0, 0.5)
    m.add(kick(0.18, 380, 130, 0.05), 0.085, 0.9).add(crack(0.05, 2000, 9000, 0.012), 0.085, 0.4)
    return m.add(mallet(hz("G5"), 0.2, 0.05), 0.085, 0.5)


@sound
def catch():
    m = Mix(0.8).add(kick(0.35, 260, 65, 0.09), 0, 0.9).add(crack(0.14, 900, 9000, 0.03), 0, 0.5)
    m.supersaw(["C5", "G5"], 0.2, 0, 0.4, release=0.17)
    m.arp(["C6", "E6", "G6"], 0.045, 0.03, 0.4, d=0.55, tau=0.13)
    return m.reverb(0.2, 0.2)


@sound
def place_fish():
    m = Mix(0.6).add(band(noise(0.25), 700, 4500) * decay(0.25, 0.06, 0.004), 0, 0.5)
    m.add(kick(0.12, 260, 100, 0.035, 1.5), 0, 0.5)
    return m.arp(["C5", "E5", "G5"], 0.055, 0.03, 0.55, mallet, d=0.3, tau=0.09).reverb(0.2, 0.15)


@sound
def reach_up():
    m = Mix(0.65).add(saw(glide(hz("G4"), hz("G5"), 0.22, 1.3), bright=1.8) * decay(0.22, 0.2, 0.02), 0, 0.3)
    m.arp(["G4", "C5", "G5"], 0.07, 0, 0.5, mallet, d=0.3, tau=0.08)
    return m.add(bell(hz("G5"), 0.4, 0.13), 0.21, 0.5).reverb(0.15, 0.15)


@sound
def pond_boost():
    m = Mix(1.4).add(saw(glide(hz("C4"), hz("C6"), 0.34, 1.4), bright=1.5) * decay(0.34, 0.5, 0.05), 0, 0.4)
    m.add(sweep(noise(0.34), glide(500, 9000, 0.34), 2) * np.linspace(0.1, 1, int(0.34 * SR)), 0, 0.6)
    m.add(kick(0.5, 230, 60, 0.13), 0.34, 0.9).supersaw(["C4", "G4", "C5", "E5"], 0.6, 0.34, 0.6, release=0.5)
    m.arp(["C6", "G6"], 0.09, 0.34, 0.4)
    return m.sparkle(0.42, 0.5, 9).reverb(0.3, 0.2)


@sound
def rod_equip():
    m = Mix(0.75).add(click(0.01), 0, 0.6).add(kick(0.1, 300, 130, 0.03), 0, 0.6)
    m.add(sweep(noise(0.16), glide(2000, 9000, 0.16), 4) * soft(np.ones(int(0.16 * SR)), 0.1, 0.05), 0.02, 0.5)
    for i, r in enumerate((1, 1.5, 2.67, 4.1)):  # a blade-like ring
        m.add(sine(hz("G5") * r, 0.55) * decay(0.55, 0.16 / (1 + i * 0.5), 0.003), 0.12, 0.35 / (i + 1), i * 0.3 - 0.45)
    return m.add(click(0.008, 4000, 12000), 0.12, 0.5).reverb(0.2, 0.2)


@sound
def new_region():
    m = Mix(2.8).add(kick(1.1, 170, 42, 0.32), 0, 1.0).add(crack(0.6, 200, 5000, 0.14), 0, 0.4)
    m.supersaw(["C3", "G3", "C4"], 1.5, 0, 0.7, attack=0.02, release=1.2)
    m.supersaw(["A3", "E4", "A4"], 0.5, 0.35, 0.4, attack=0.12, release=0.15)
    m.supersaw(["C4", "G4", "D5", "E5", "G5"], 1.6, 0.8, 0.75, attack=0.03, release=1.3)
    m.add(kick(0.7, 180, 50, 0.2), 0.8, 0.8).arp(["G5", "C6", "D6", "G6", "C7"], 0.09, 0.8, 0.3, d=1.0, tau=0.3)
    return m.sparkle(1.1, 1.0, 14).reverb(0.55, 0.3)


# --- Egg: tag climb and hatch ---


@sound
def luck_tick():
    return Mix(0.2).add(click(0.007, 3000, 11000), 0, 0.6).add(mallet(hz("C5"), 0.18, 0.035)).add(
        bell(hz("C6"), 0.18, 0.035), 0, 0.35
    )


@sound
def luck_pop():
    m = Mix(0.5).add(pop(300, 1400, 0.07), 0, 0.9).add(kick(0.12, 260, 100, 0.035), 0, 0.5)
    return m.add(bell(hz("C6"), 0.4, 0.11), 0.03, 0.45, -0.3).add(bell(hz("G6"), 0.4, 0.09), 0.04, 0.3, 0.3)


@sound
def luck_total():
    m = Mix(1.5).add(kick(0.6, 210, 52, 0.16), 0, 1.0).add(crack(0.25, 500, 8000, 0.05), 0, 0.45)
    m.supersaw(["C4", "G4", "C5", "E5", "G5"], 0.8, 0, 0.75, release=0.65)
    return m.arp(["C6", "E6", "G6"], 0.05, 0.02, 0.35).sparkle(0.15, 0.7, 12).reverb(0.35, 0.22)


@sound
def egg_slam():
    m = Mix(0.9).add(kick(0.6, 240, 46, 0.15, 4), 0, 1.0).add(crack(0.3, 250, 6000, 0.05), 0, 0.7)
    m.supersaw(["C3", "G3", "C4"], 0.35, 0, 0.45, release=0.3)
    return m.add(click(0.01), 0, 0.6).reverb(0.25, 0.2)


@sound
def egg_wobble():
    m = Mix(0.34)
    for at, f, pan in ((0, 392, -0.4), (0.1, 330, 0.4)):
        m.add(mallet(f, 0.18, 0.035), at, 0.9, pan).add(crack(0.03, 800, 5000, 0.007), at, 0.4, pan)
    return m


@sound
def egg_rankup():
    m = Mix(1.0).add(sweep(noise(0.18), glide(800, 8000, 0.18), 2) * np.linspace(0.15, 1, int(0.18 * SR)), 0, 0.5)
    m.arp(["C5", "D5", "E5", "G5", "A5"], 0.034, 0, 0.35, mallet, d=0.15, tau=0.05)
    m.add(kick(0.35, 240, 65, 0.09), 0.18, 0.8).supersaw(["C5", "G5", "C6"], 0.4, 0.18, 0.5, release=0.35)
    return m.add(bell(hz("C6"), 0.7, 0.18), 0.18, 0.5).sparkle(0.22, 0.35, 6).reverb(0.25, 0.2)


@sound
def egg_charge():
    d = 1.1
    n = int(d * SR)
    k = np.linspace(0, 1, n)
    rise = 0.25 + 0.75 * k**1.5
    pulse = 1 - 0.55 * (0.5 + 0.5 * np.sin(2 * np.pi * np.cumsum(glide(7, 34, d)) / SR))  # tremolo speeds up
    m = Mix(d)
    for cents, pan in ((-12, -0.7), (0, 0), (11, 0.7)):
        m.add(saw(glide(hz("C4"), hz("C6"), d, 1.6) * 2 ** (cents / 1200), bright=1.5) * rise * pulse, 0, 0.3, pan)
    m.add(sweep(noise(d), glide(400, 10000, d), 2.5) * rise, 0, 0.8).add(sine(glide(65, 130, d)) * rise, 0, 0.3)
    return m


@sound
def egg_burst():
    m = Mix(1.4).add(kick(0.7, 280, 44, 0.18, 4), 0, 1.0).add(crack(0.5, 300, 9000, 0.09), 0, 0.8)
    m.add(pop(250, 1500, 0.08), 0, 0.6)
    for _ in range(16):  # shell pieces
        at = 0.02 + rng.exponential(0.11)
        m.add(crack(0.03, 1500, 8000, 0.006), at, rng.uniform(0.15, 0.45), rng.uniform(-0.9, 0.9))
    m.supersaw(["C4", "G4", "E5"], 0.5, 0.01, 0.4, release=0.45)
    return m.sparkle(0.08, 0.8, 16).reverb(0.35, 0.22)


@sound
def confetti():
    m = Mix(1.2).add(kick(0.15, 350, 110, 0.04), 0, 0.7).add(crack(0.12, 900, 9000, 0.025), 0, 0.8)
    m.add(pop(400, 1700, 0.06), 0, 0.6)
    for i in range(45):  # paper flutter
        at = 0.05 + 0.85 * (i / 45) ** 1.3
        g = 0.28 * (1 - i / 50)
        m.add(band(noise(0.02), 3000, 11000) * decay(0.02, 0.006, 0.002), at, g, rng.uniform(-1, 1))
    return m.sparkle(0.06, 0.7, 12).reverb(0.25, 0.15)


def fanfare(d, pickup, step, chords, sparkles, boom):
    """Reveal fanfare: pickup notes, then a hit on every chord [(at, notes, length)]; the last one rings out."""
    m = Mix(d).add(kick(0.4, 220, 60, 0.1), 0, 0.6)
    m.arp(pickup, step, 0, 0.45, mallet, d=0.3, tau=0.09).arp(pickup, step, 0, 0.2, d=0.4, tau=0.1)
    for i, (at, notes, length) in enumerate(chords):
        last = i == len(chords) - 1
        m.add(kick(0.7, 220, 48, 0.1 + 0.05 * boom), at, 0.5 + 0.12 * boom)
        m.add(crack(0.4, 400, 8000, 0.03 + 0.015 * boom), at, 0.1 * boom)
        m.supersaw(notes, length, at, 0.45 + 0.08 * boom, release=length * 0.8 if last else 0.06)
        m.arp([notes[-1][0] + "6", "G6"] if last else [notes[-1][0] + "6"], 0.07, at, 0.35, d=1.0, tau=0.28)
        if last and sparkles:
            m.sparkle(at + 0.08, d - at - 0.35, sparkles, 0.2)
    return m


@sound
def reveal_common():
    return fanfare(1.0, ["C5", "E5"], 0.09, [(0.18, ["G4", "C5", "E5"], 0.45)], 0, 0).reverb(0.2, 0.18)


@sound
def reveal_rare():
    chords = [(0.24, ["C4", "G4", "C5", "E5"], 0.8)]
    return fanfare(1.45, ["G4", "C5", "E5"], 0.08, chords, 9, 1).reverb(0.3, 0.2)


@sound
def reveal_legendary():
    chords = [(0.3, ["A3", "E4", "A4", "C5"], 0.26), (0.58, ["C4", "G4", "C5", "E5", "G5"], 1.1)]
    return fanfare(2.05, ["G4", "C5", "E5", "G5"], 0.075, chords, 18, 2).reverb(0.4, 0.24)


@sound
def reveal_mythic():
    chords = [
        (0.36, ["A3", "E4", "A4", "C5"], 0.24),
        (0.62, ["G3", "D4", "G4", "D5"], 0.24),
        (0.9, ["C3", "G3", "C4", "G4", "E5", "G5"], 1.4),
    ]
    m = fanfare(2.6, ["E4", "A4", "C5", "E5", "A5"], 0.07, chords, 28, 3)
    m.add(sweep(noise(0.5), glide(500, 9000, 0.5), 2) * np.linspace(0.05, 1, int(0.5 * SR)), 0.4, 0.4)
    return m.reverb(0.5, 0.27)


@sound
def reveal_secret():
    chords = [
        (0.5, ["A2", "E3", "A3", "E4"], 0.36),
        (0.88, ["G3", "D4", "G4", "D5"], 0.22),
        (1.12, ["C3", "G3", "C4", "G4", "C5", "E5", "G5"], 1.7),
    ]
    m = fanfare(3.1, ["A4", "C5", "E5", "A5", "C6", "E6"], 0.075, chords, 40, 4)
    m.add(kick(1.0, 130, 38, 0.3, 4), 0, 0.7)
    m.add(sweep(noise(0.62), glide(300, 11000, 0.62), 2.5) * np.linspace(0.05, 1, int(0.62 * SR)) ** 1.5, 0.5, 0.6)
    m.arp(["C6", "D6", "E6", "G6", "A6", "C7"], 0.07, 1.2, 0.25, d=0.9, tau=0.25)
    return m.reverb(0.6, 0.3)


# --- mastering ---


def loudness(x):
    """Loudest 60 ms, A-weighted, in dB."""
    f = np.fft.rfftfreq(len(x) * 2, 1 / SR)
    f2 = f**2
    a = 12194**2 * f2**2 / ((f2 + 20.6**2) * np.sqrt((f2 + 107.7**2) * (f2 + 737.9**2)) * (f2 + 12194**2)) * 1.2589
    w = np.fft.irfft(np.fft.rfft(x, len(x) * 2, axis=0) * a[:, None], axis=0)[: len(x)]
    power = np.convolve((w**2).mean(axis=1), np.ones(2646) / 2646)
    return 10 * np.log10(power.max() + 1e-12)


def limit(x):
    """Straight below 60% of the ceiling, soft above it."""
    knee = CEILING * 0.6
    over = np.maximum(np.abs(x) - knee, 0)
    room = CEILING - knee
    return np.where(over > 0, np.sign(x) * (knee + room * np.tanh(over / room)), x)


def master(x, name):
    x = np.stack([band(x[:, 0], 35, 17000), band(x[:, 1], 35, 17000)], axis=1)
    level = np.abs(x).max(axis=1)
    loud = np.flatnonzero(level > level.max() * 0.0025)  # -52 dB
    x = x[max(0, loud[0] - 20) : loud[-1] + 1]
    x /= np.abs(x).max()
    gain = 1.0
    for _ in range(8):  # at most +6 dB into the limiter, so hits stay hits
        gain = min(gain * 10 ** ((LOUDNESS - loudness(limit(x * gain))) / 20), 2 * CEILING)
    x = limit(x * gain)
    x[:20] *= np.linspace(0, 1, 20)[:, None]
    n = min(int((0.008 if name == "egg_charge" else 0.03) * SR), len(x) // 3)
    x[-n:] *= (np.cos(np.linspace(0, np.pi / 2, n)) ** 2)[:, None]
    return x


def make(name):
    global rng
    rng = np.random.default_rng(sum(ord(c) * (i + 1) for i, c in enumerate(name)))  # same file every run
    pcm = np.round(master(SOUNDS[name]().x, name) * 32767).astype("<i2")
    with wave.open(str(OUT / f"{name}.wav"), "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


def load(name):
    with wave.open(str(OUT / f"{name}.wav"), "rb") as w:
        assert (w.getframerate(), w.getsampwidth(), w.getnchannels()) == (SR, 2, 2), name
        return np.frombuffer(w.readframes(w.getnframes()), "<i2").reshape(-1, 2) / 32768


def check(name):
    x = load(name)
    level = np.abs(x).max(axis=1)
    peak = 20 * np.log10(level.max())
    rms = 10 * np.log10((x**2).mean())
    power = (np.abs(np.fft.rfft(x, axis=0)) ** 2).sum(axis=1)
    centroid = (power * np.fft.rfftfreq(len(x), 1 / SR)).sum() / power.sum()
    lead = np.argmax(level > 0.01) / SR * 1000
    ends = max(level[0], level[-1])
    jump = np.abs(np.diff(x[-20:], axis=0)).max()
    print(
        f"{name:17}{len(x) / SR:6.2f} s  peak {peak:5.1f}  rms {rms:6.1f}  loud {loudness(x):6.1f} dB"
        f"  centroid {centroid:5.0f} Hz  lead {lead:4.1f} ms"
    )
    assert peak <= -1, f"{name}: peak {peak}"
    assert lead < 10, f"{name}: {lead} ms of silence first"
    assert ends < 0.002 and jump < 0.01, f"{name}: click at an end"
    return len(x) / SR


def sheet(names):
    import matplotlib

    matplotlib.use("Agg")
    import matplotlib.pyplot as plt

    folder = ROOT / "out" / "sfx"
    folder.mkdir(parents=True, exist_ok=True)
    for page in range(0, len(names), 20):
        fig, axes = plt.subplots(5, 8, figsize=(22, 13))
        for i in range(20):
            wav, spec = axes[i // 4][i % 4 * 2], axes[i // 4][i % 4 * 2 + 1]
            if page + i >= len(names):
                wav.axis("off")
                spec.axis("off")
                continue
            x = load(names[page + i])
            wav.plot(np.arange(len(x)) / SR, x[:, 0], lw=0.4)
            wav.set_ylim(-1, 1)
            wav.set_title(names[page + i])
            spec.specgram(x.mean(axis=1) + 1e-9, NFFT=512, Fs=SR, noverlap=384, vmin=-130, vmax=-40)
            spec.set_ylim(0, 16000)
        fig.tight_layout()
        fig.savefig(folder / f"sheet_{page // 20 + 1}.png", dpi=70)


if __name__ == "__main__":
    names = [a for a in sys.argv[1:] if a != "--sheet"] or list(SOUNDS)
    OUT.mkdir(parents=True, exist_ok=True)
    for each in names:
        make(each)
    print(f"{len(names)} sounds, {sum(check(n) for n in names):.1f} s, all checks passed")
    if "--sheet" in sys.argv:
        sheet(names)
