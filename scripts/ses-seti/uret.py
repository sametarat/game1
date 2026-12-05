#!/usr/bin/env python3
"""Builds Mix Anything's tonal sound kit: every pitched sound in ONE key (C major pentatonic:
C D E G A), all made from the same few soft instruments (bell, marimba, pluck, soft brass), so
they always sound like one family and never clash when they overlap.

Output: assets/sesler/<key>.ogg (one per catalog key) and assets/sesler/onizleme.mp3 (all of
them in a row, for listening). Re-run after changing a recipe; deterministic (fixed seed).
"""

from pathlib import Path
import subprocess

import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, lfilter

SR = 44100
OUT = Path(__file__).resolve().parents[2] / "assets" / "sesler"
RNG = np.random.default_rng(7)

# C major pentatonic, MIDI note numbers -> Hz. Only these notes are ever used.
NOTE = {"C": 0, "D": 2, "E": 4, "G": 7, "A": 9}


def hz(name: str, octave: int) -> float:
    midi = 12 * (octave + 1) + NOTE[name]
    return 440.0 * 2 ** ((midi - 69) / 12)


def silence(sec):
    return np.zeros(int(SR * sec))


def env(n, attack=0.004, decay=0.4):
    t = np.arange(n) / SR
    a = np.clip(t / attack, 0, 1)
    return a * np.exp(-t / decay)


def bell(f, dur=1.2, decay=0.5, bright=1.0):
    n = int(SR * dur)
    t = np.arange(n) / SR
    out = np.zeros(n)
    for ratio, amp, dk in ((1, 1.0, 1.0), (2.0, 0.45 * bright, 0.6), (3.0, 0.2 * bright, 0.4), (4.2, 0.12 * bright, 0.25)):
        out += amp * np.sin(2 * np.pi * f * ratio * t) * env(n, 0.003, decay * dk)
    return out


def marimba(f, dur=0.5, decay=0.18):
    n = int(SR * dur)
    t = np.arange(n) / SR
    out = np.sin(2 * np.pi * f * t) * env(n, 0.002, decay)
    out += 0.35 * np.sin(2 * np.pi * f * 4 * t) * env(n, 0.001, decay * 0.25)
    return out


def pluck(f, dur=0.8):
    n = int(SR * dur)
    period = int(SR / f)
    buf = RNG.uniform(-1, 1, period)
    out = np.zeros(n)
    for i in range(n):
        out[i] = buf[i % period]
        buf[i % period] = 0.5 * (buf[i % period] + buf[(i + 1) % period]) * 0.996
    return lowpass(out, 4000) * env(n, 0.002, 0.5)


def brass(f, dur=1.0):
    n = int(SR * dur)
    t = np.arange(n) / SR
    saw = 2 * ((f * t) % 1) - 1
    saw += 0.5 * (2 * ((f * 1.003 * t) % 1) - 1)
    a = np.clip(t / 0.06, 0, 1) * np.exp(-np.clip(t - dur * 0.6, 0, None) / 0.25)
    return lowpass(saw, 1800) * a * 0.6


def lowpass(x, cutoff):
    b, a = butter(2, cutoff / (SR / 2))
    return lfilter(b, a, x)


def place(parts, total=None):
    """parts: list of (start_sec, signal, gain)."""
    end = max(s + len(sig) / SR for s, sig, _ in parts)
    n = int(SR * (total or end + 0.05))
    out = np.zeros(n)
    for s, sig, g in parts:
        i = int(SR * s)
        j = min(n, i + len(sig))
        out[i:j] += g * sig[: j - i]
    return out


def room(x, wet=0.18):
    """The shared 'glue': one small soft room on every sound."""
    out = x.copy()
    for delay, g in ((0.031, 0.5), (0.047, 0.4), (0.073, 0.3), (0.11, 0.2)):
        d = int(SR * delay)
        out[d:] += wet * g * x[:-d]
    return lowpass(out, 9000)


def finish(x, peak=0.8):
    x = room(x)
    m = np.max(np.abs(x)) or 1
    x = x / m * peak
    fade = int(SR * 0.01)
    x[-fade:] *= np.linspace(1, 0, fade)
    return x


def arp(notes, step, inst=bell, gain=0.8, **kw):
    return place([(i * step, inst(hz(n, o), **kw), gain) for i, (n, o) in enumerate(notes)])


def boing(base, dur=0.6):
    n = int(SR * dur)
    t = np.arange(n) / SR
    f = base * (1 + 0.9 * np.exp(-t * 9) * np.cos(2 * np.pi * 7 * t))
    phase = 2 * np.pi * np.cumsum(f) / SR
    return np.sin(phase) * env(n, 0.003, 0.25)


KIT = {
    # Interface: short, quiet marimba taps.
    "ui.click": lambda: marimba(hz("G", 6), 0.15, 0.05),
    "ui.pop": lambda: arp([("C", 6), ("E", 6)], 0.05, marimba, decay=0.08),
    "ui.open": lambda: arp([("C", 5), ("G", 5)], 0.06, marimba),
    "ui.close": lambda: arp([("G", 5), ("C", 5)], 0.06, marimba),
    "ui.boop": lambda: arp([("A", 4), ("E", 4)], 0.09, marimba, decay=0.12),
    # Money.
    "coin.small": lambda: arp([("E", 6), ("G", 6)], 0.05, bell, decay=0.25),
    "coin.big": lambda: arp([("C", 6), ("E", 6), ("G", 6), ("C", 7)], 0.045, bell, decay=0.3),
    "purchase": lambda: place([(0, arp([("C", 6), ("E", 6), ("G", 6), ("C", 7)], 0.045, bell, decay=0.3), 1),
                               (0.2, pluck(hz("C", 4), 0.9), 0.5), (0.2, pluck(hz("G", 4), 0.9), 0.4)]),
    # Mix moment.
    "mix.beep": lambda: arp([("C", 6), ("E", 6), ("G", 6)], 0.09, lambda f, **k: marimba(f, 0.12, 0.04)),
    "mix.tick": lambda: marimba(hz("E", 5), 0.2, 0.06),
    # Reveals: one family, growing size.
    "rarity.Common": lambda: place([(0, bell(hz("C", 6)), .7), (0.03, bell(hz("E", 6)), .6), (0.06, bell(hz("G", 6)), .6)]),
    "rarity.Rare": lambda: place([(0, arp([("C", 5), ("E", 5), ("G", 5), ("C", 6), ("E", 6), ("G", 6)], 0.07, bell), 1),
                                  (0.45, bell(hz("C", 7), 1.4, 0.8, 0.6), 0.4)]),
    "rarity.Epic": lambda: place([(0, brass(hz("C", 4), 0.35), .7), (0.0, brass(hz("G", 4), 0.35), .5),
                                  (0.4, brass(hz("C", 4), 1.6), .8), (0.4, brass(hz("E", 4), 1.6), .6), (0.4, brass(hz("G", 4), 1.6), .6),
                                  (0.4, arp([("C", 6), ("E", 6), ("G", 6), ("C", 7), ("E", 7)], 0.08, bell), .6),
                                  (0.4, pluck(hz("C", 3), 1.5), .5)]),
    "discovery.reward": lambda: arp([("G", 5), ("C", 6), ("E", 6), ("G", 6)], 0.08, bell, decay=0.4),
    "billboard.drop": lambda: arp([("G", 5), ("C", 6)], 0.07, bell, decay=0.35),
    "gloop": lambda: boing(hz("C", 4)),
    # Mystery Egg.
    "egg.hint": lambda: bell(hz("C", 6), 0.7, 0.25, 0.5),
    "egg.crack1": lambda: place([(0, marimba(hz("D", 5), 0.3, 0.08), 1), (0, RNG.uniform(-1, 1, 900) * env(900, 0.0005, 0.005), .4)]),
    "egg.crack2": lambda: place([(0, marimba(hz("E", 5), 0.3, 0.08), 1), (0, RNG.uniform(-1, 1, 900) * env(900, 0.0005, 0.005), .5)]),
    "egg.crack3": lambda: place([(0, marimba(hz("G", 5), 0.3, 0.08), 1), (0, RNG.uniform(-1, 1, 1200) * env(1200, 0.0005, 0.007), .6)]),
    # Equipment.
    "equip.on": lambda: arp([("E", 5), ("A", 5)], 0.06, marimba, decay=0.1),
    "equip.off": lambda: arp([("A", 5), ("E", 5)], 0.06, marimba, decay=0.08),
}

def sleigh_bells(dur=1.2, shakes=6):
    n = int(SR * dur)
    out = np.zeros(n)
    for k in range(shakes):
        s = int(SR * (k * dur / shakes + RNG.uniform(0, 0.03)))
        m = int(SR * 0.18)
        t = np.arange(m) / SR
        tone = sum(np.sin(2 * np.pi * f * t) for f in (hz("E", 7), hz("G", 7) * 1.002, hz("C", 8)))
        noise = RNG.normal(0, 1, m)
        x = (0.6 * tone + 0.5 * noise) * np.exp(-t / 0.05)
        out[s:s + m] += x[: max(0, min(m, n - s))]
    b, a = butter(2, [4500 / (SR / 2), 12000 / (SR / 2)], btype="band")
    return lfilter(b, a, out) + 0.15 * out


def sneeze():
    n1 = int(SR * 0.5)
    t1 = np.arange(n1) / SR
    inhale = lowpass(RNG.normal(0, 1, n1), 2500) * (t1 / 0.5) ** 2 * 0.4
    n2 = int(SR * 0.35)
    t2 = np.arange(n2) / SR
    burst = lowpass(RNG.normal(0, 1, n2), 3000) * np.exp(-t2 / 0.08)
    return place([(0, inhale, 1.0), (0.5, burst, 1.0), (0.5, marimba(hz("C", 4), 0.4, 0.15), 0.6)])


KIT.update({
    "kis.jingle": lambda: sleigh_bells(),
    "kis.motif": lambda: place([(0, sleigh_bells(0.6, 3), 0.6), (0.1, arp([("G", 5), ("A", 5), ("C", 6), ("E", 6)], 0.14, bell, decay=0.35), 0.9)]),
    "kis.giggle": lambda: arp([("E", 5), ("G", 5), ("A", 5), ("G", 5), ("A", 5), ("C", 6)], 0.07, marimba, decay=0.08),
    "kis.sneeze": lambda: sneeze(),
    "kis.grow": lambda: arp([("C", 5), ("D", 5), ("E", 5), ("G", 5), ("A", 5), ("C", 6)], 0.09, bell, decay=0.3),
    "kis.gift": lambda: place([(0, boing(hz("G", 4), 0.25), 0.5), (0.12, arp([("C", 6), ("E", 6), ("G", 6), ("C", 7)], 0.05, bell, decay=0.3), 0.9)]),
    "kis.tree": lambda: place([(0, sleigh_bells(0.8, 4), 0.5), (0.05, bell(hz("C", 5), 2.0, 1.0), 0.5), (0.05, bell(hz("E", 5), 2.0, 1.0), 0.5), (0.05, bell(hz("G", 5), 2.0, 1.0), 0.5), (0.3, arp([("C", 6), ("E", 6), ("G", 6), ("C", 7)], 0.08, bell), 0.7)]),
})

# Loudness by role: interface quiet, reveals loud (peak values, before the game's own groups).
PEAK = {"ui": 0.45, "coin": 0.55, "purchase": 0.6, "mix": 0.5, "rarity": 0.8, "discovery": 0.7,
        "billboard": 0.5, "gloop": 0.6, "egg": 0.55, "equip": 0.5, "kis": 0.55}


# A few sounds are naturally louder than their role (long sustain or low notes): trim them.
PEAK_KEY = {"gloop": 0.42, "egg.hint": 0.38, "rarity.Common": 0.65, "kis.jingle": 0.4, "kis.sneeze": 0.5}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    preview = []
    for key, make in KIT.items():
        x = finish(make(), PEAK_KEY.get(key, PEAK[key.split(".")[0]]))
        wav = OUT / f"{key}.wav"
        wavfile.write(wav, SR, (x * 32767).astype(np.int16))
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", str(wav), "-c:a", "libvorbis", "-q:a", "6",
                        str(OUT / f"{key}.ogg")], check=True)
        wav.unlink()
        preview += [x, silence(0.6)]
        print(f"{key:18} {len(x) / SR:.2f}s")
    tmp = OUT / "onizleme.wav"
    wavfile.write(tmp, SR, (np.concatenate(preview) * 32767).astype(np.int16))
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", str(tmp), "-b:a", "160k", str(OUT / "onizleme.mp3")], check=True)
    tmp.unlink()


if __name__ == "__main__":
    main()
