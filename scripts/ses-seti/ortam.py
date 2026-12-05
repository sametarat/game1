#!/usr/bin/env python3
"""Builds the zone ambience loops (non-melodic beds, plus sparse notes only from the game's key,
C major pentatonic, so they never clash with the tonal kit). Each loop is 20 s and seamless
(the tail is crossfaded into the head). Output: assets/sesler/ambience.<Zone>.ogg and
assets/sesler/ortam-onizleme.mp3. Deterministic (fixed seed).
"""

from pathlib import Path
import subprocess

import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, lfilter

SR = 44100
LOOP = 20.0
FADE = 2.0
OUT = Path(__file__).resolve().parents[2] / "assets" / "sesler"
RNG = np.random.default_rng(11)
PENTA = [0, 2, 4, 7, 9]


def note(i, octave):
    midi = 12 * (octave + 1) + PENTA[i % 5]
    return 440.0 * 2 ** ((midi - 69) / 12)


def filt(x, lo=None, hi=None):
    if lo and hi:
        b, a = butter(2, [lo / (SR / 2), hi / (SR / 2)], btype="band")
    elif hi:
        b, a = butter(2, hi / (SR / 2))
    else:
        b, a = butter(2, lo / (SR / 2), btype="high")
    return lfilter(b, a, x)


def length():
    return int(SR * (LOOP + FADE))


def wind(amount=1.0, cutoff=500):
    n = length()
    t = np.arange(n) / SR
    noise = filt(RNG.normal(0, 1, n), hi=cutoff)
    swell = 0.6 + 0.4 * np.sin(2 * np.pi * t / 7.3) * np.sin(2 * np.pi * t / 4.1 + 1)
    return noise * swell * amount


def bubbles(rate, lo, hi, decay=0.06, amount=1.0, wobble=0.0):
    n = length()
    out = np.zeros(n)
    count = int(rate * (LOOP + FADE))
    for _ in range(count):
        start = RNG.integers(0, n - SR // 2)
        f0 = RNG.uniform(lo, hi)
        dur = int(SR * decay * 4)
        tt = np.arange(dur) / SR
        f = f0 * (1 + 1.2 * tt / (decay * 4)) * (1 + wobble * np.sin(2 * np.pi * 18 * tt))
        ph = 2 * np.pi * np.cumsum(f) / SR
        out[start:start + dur] += np.sin(ph) * np.exp(-tt / decay) * RNG.uniform(0.4, 1.0)
    return out * amount


def crackle(rate, amount=1.0):
    n = length()
    out = np.zeros(n)
    for _ in range(int(rate * (LOOP + FADE))):
        s = RNG.integers(0, n - 400)
        k = RNG.normal(0, 1, 300) * np.exp(-np.arange(300) / 40)
        out[s:s + 300] += k * RNG.uniform(0.3, 1.0)
    return filt(out, lo=1500, hi=6000) * amount


def rumble(amount=1.0):
    n = length()
    t = np.arange(n) / SR
    return filt(RNG.normal(0, 1, n), hi=110) * (0.7 + 0.3 * np.sin(2 * np.pi * t / 9)) * amount


def hum(f=110, amount=1.0):
    n = length()
    t = np.arange(n) / SR
    return (np.sin(2 * np.pi * f * t) + 0.4 * np.sin(2 * np.pi * 2 * f * t)) * (0.8 + 0.2 * np.sin(2 * np.pi * t / 5)) * amount


def plinks(rate, octave, amount=1.0, chirp=False):
    """Sparse soft notes from the pentatonic scale (music box or bird-like chirps)."""
    n = length()
    out = np.zeros(n)
    for _ in range(int(rate * (LOOP + FADE))):
        s = RNG.integers(0, n - SR)
        f = note(int(RNG.integers(0, 5)), octave)
        dur = int(SR * (0.25 if chirp else 0.9))
        tt = np.arange(dur) / SR
        if chirp:
            ff = f * (1 + 0.06 * np.sin(2 * np.pi * 22 * tt))
            sig = np.sin(2 * np.pi * np.cumsum(ff) / SR) * np.exp(-tt / 0.06)
        else:
            sig = (np.sin(2 * np.pi * f * tt) + 0.3 * np.sin(2 * np.pi * 2 * f * tt)) * np.exp(-tt / 0.35)
        out[s:s + dur] += sig * RNG.uniform(0.5, 1.0)
    return out * amount


def make_loop(x, target_db=-30.0):
    loop_n = int(SR * LOOP)
    fade_n = int(SR * FADE)
    head = x[:loop_n].copy()
    tail = x[loop_n:loop_n + fade_n]
    ramp = np.linspace(0, 1, fade_n)
    head[:fade_n] = head[:fade_n] * ramp + tail * (1 - ramp)
    rms = np.sqrt(np.mean(head ** 2)) or 1
    head *= (10 ** (target_db / 20)) / rms
    peak = np.max(np.abs(head))
    if peak > 0.5:
        head *= 0.5 / peak
    return head


ZONES = {
    # Plaza: the cauldron's gentle bubbling, a light breeze, a few birds.
    "ambience.Plaza": lambda: bubbles(5, 180, 420, 0.07) + wind(0.25) + plinks(0.25, 7, 0.25, chirp=True),
    # Volcano: low warm rumble, slow lava blorps, small crackles. Cartoon, never scary.
    "ambience.Volcano": lambda: rumble(1.4) + bubbles(2, 70, 160, 0.12, 1.2) + crackle(6, 0.5),
    # Slime Lab: wobbly gloops and a soft lab hum.
    "ambience.SlimeLab": lambda: bubbles(7, 220, 520, 0.08, 0.9, wobble=0.15) + hum(110, 0.08) + wind(0.1, 300),
    # Toy Market: soft breeze and a faraway music box, very sparse, in the game's key.
    "ambience.ToyMarket": lambda: wind(0.35, 700) + plinks(0.6, 6, 0.35),
}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    preview = []
    for key, make in ZONES.items():
        x = make_loop(make())
        wav = OUT / f"{key}.wav"
        wavfile.write(wav, SR, (x * 32767).astype(np.int16))
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", str(wav), "-c:a", "libvorbis", "-q:a", "5",
                        str(OUT / f"{key}.ogg")], check=True)
        wav.unlink()
        preview += [x[: SR * 8], np.zeros(SR // 2)]
        print(key, "ok")
    tmp = OUT / "ortam-onizleme.wav"
    pv = np.concatenate(preview)
    pv = pv / (np.max(np.abs(pv)) or 1) * 0.8
    wavfile.write(tmp, SR, (pv * 32767).astype(np.int16))
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", str(tmp), "-b:a", "160k", str(OUT / "ortam-onizleme.mp3")], check=True)
    tmp.unlink()


if __name__ == "__main__":
    main()
