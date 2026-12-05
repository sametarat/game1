#!/usr/bin/env python3
"""Mix Anything's main theme: an original, happy 16-bar loop in the game's key (melody only from
C major pentatonic over C - Am - F - G), with one arrangement per zone. All versions share tempo,
length and melody, so the game can crossfade between zones without the music jumping.

Output: assets/sesler/music.<Zone>.ogg (seamless loops) and assets/sesler/muzik-onizleme.mp3.
"""

from pathlib import Path
import subprocess

import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, lfilter

SR = 44100
BPM = 112
BEAT = 60 / BPM
BARS = 16
LOOP = BARS * 4 * BEAT
OUT = Path(__file__).resolve().parents[2] / "assets" / "sesler"
RNG = np.random.default_rng(3)

SEMI = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def hz(name, octave):
    return 440.0 * 2 ** ((12 * (octave + 1) + SEMI[name] - 69) / 12)


def lp(x, cutoff):
    b, a = butter(2, cutoff / (SR / 2))
    return lfilter(b, a, x)


def hp(x, cutoff):
    b, a = butter(2, cutoff / (SR / 2), btype="high")
    return lfilter(b, a, x)


def adsr(n, a=0.005, d=0.3):
    t = np.arange(n) / SR
    return np.clip(t / a, 0, 1) * np.exp(-t / d)


# --- instruments -------------------------------------------------------------
def marimba(f, dur):
    n = int(SR * max(dur, 0.35))
    t = np.arange(n) / SR
    return np.sin(2 * np.pi * f * t) * adsr(n, 0.002, 0.22) + 0.3 * np.sin(2 * np.pi * 4 * f * t) * adsr(n, 0.001, 0.05)


def bell(f, dur):
    n = int(SR * max(dur, 1.0))
    t = np.arange(n) / SR
    out = np.zeros(n)
    for r, a, d in ((1, 1, 0.9), (2, 0.4, 0.5), (3, 0.18, 0.3), (4.2, 0.1, 0.2)):
        out += a * np.sin(2 * np.pi * f * r * t) * adsr(n, 0.002, d * 0.8)
    return out * 0.7


def musicbox(f, dur):
    n = int(SR * 1.2)
    t = np.arange(n) / SR
    return (np.sin(2 * np.pi * f * t) + 0.25 * np.sin(2 * np.pi * 3 * f * t)) * adsr(n, 0.001, 0.45) * 0.8


def wobble(f, dur):
    n = int(SR * max(dur, 0.3))
    t = np.arange(n) / SR
    ff = f * (1 + 0.012 * np.sin(2 * np.pi * 6 * t))
    sq = np.sign(np.sin(2 * np.pi * np.cumsum(ff) / SR))
    return lp(sq, 2200) * adsr(n, 0.01, min(dur, 0.4)) * 0.45


def pluck(f, dur):
    n = int(SR * max(dur, 0.5))
    period = max(2, int(SR / f))
    buf = RNG.uniform(-1, 1, period)
    out = np.zeros(n)
    for i in range(n):
        out[i] = buf[i % period]
        buf[i % period] = 0.5 * (buf[i % period] + buf[(i + 1) % period]) * 0.994
    return lp(out, 3000) * adsr(n, 0.002, 0.6)


def bass(f, dur):
    n = int(SR * dur)
    t = np.arange(n) / SR
    x = np.sin(2 * np.pi * f * t) + 0.3 * np.sin(2 * np.pi * 2 * f * t)
    env = np.clip(t / 0.01, 0, 1) * np.exp(-t / (dur * 0.9))
    return x * env * 0.9


def kick():
    n = int(SR * 0.25)
    t = np.arange(n) / SR
    f = 110 * np.exp(-t * 18) + 45
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.12)


def shaker():
    n = int(SR * 0.06)
    return hp(RNG.normal(0, 1, n), 5000) * np.exp(-np.arange(n) / SR / 0.02) * 0.35


def clap():
    n = int(SR * 0.15)
    x = hp(lp(RNG.normal(0, 1, n), 3500), 900)
    return x * np.exp(-np.arange(n) / SR / 0.05) * 0.5


def tom(f=110):
    n = int(SR * 0.3)
    t = np.arange(n) / SR
    return np.sin(2 * np.pi * np.cumsum(f * (1 + np.exp(-t * 20))) / SR) * np.exp(-t / 0.15)


# --- score ---------------------------------------------------------------------
# Melody: (note, octave, start beat, length in beats). Only C D E G A.
A_PHRASE = [("E", 5, 0, .5), ("G", 5, .5, .5), ("A", 5, 1, .5), ("G", 5, 1.5, .5), ("E", 5, 2, .5), ("D", 5, 2.5, .5), ("C", 5, 3, 1),
            ("D", 5, 4, .5), ("E", 5, 4.5, .5), ("G", 5, 5, .5), ("E", 5, 5.5, .5), ("D", 5, 6, 2),
            ("E", 5, 8, .5), ("G", 5, 8.5, .5), ("A", 5, 9, .5), ("C", 6, 9.5, .5), ("A", 5, 10, .5), ("G", 5, 10.5, .5), ("E", 5, 11, 1),
            ("G", 5, 12, .5), ("A", 5, 12.5, .5), ("G", 5, 13, .5), ("E", 5, 13.5, .5), ("D", 5, 14, .5), ("C", 5, 14.5, 1.5)]
B_PHRASE = [("A", 5, 0, 1), ("G", 5, 1, .5), ("A", 5, 1.5, .5), ("C", 6, 2, 1), ("A", 5, 3, 1),
            ("G", 5, 4, .5), ("E", 5, 4.5, .5), ("G", 5, 5, .5), ("A", 5, 5.5, .5), ("G", 5, 6, 2),
            ("E", 5, 8, .5), ("D", 5, 8.5, .5), ("E", 5, 9, .5), ("G", 5, 9.5, .5), ("A", 5, 10, 1), ("G", 5, 11, 1),
            ("E", 5, 12, .5), ("G", 5, 12.5, .5), ("D", 5, 13, 1), ("C", 5, 14, 2)]
MELODY = [(n, o, s, d) for n, o, s, d in A_PHRASE] + [(n, o, s + 16, d) for n, o, s, d in A_PHRASE] + \
         [(n, o, s + 32, d) for n, o, s, d in B_PHRASE] + [(n, o, s + 48, d) for n, o, s, d in A_PHRASE]
# Chords per bar (root, chord tones for the backing). C Am F G, repeated.
CHORDS = [("C", ["C", "E", "G"]), ("A", ["A", "C", "E"]), ("F", ["F", "A", "C"]), ("G", ["G", "D", "G"])] * 4

ARRANGEMENTS = {
    # Plaza: the main theme, marimba lead, warm pluck chords, soft beat.
    "Plaza": {"lead": marimba, "lead_oct": 0, "chords": pluck, "counter": bell, "drums": ("kick", "shaker", "clap")},
    # Toy Market: music box lead, light and twinkly, no kick.
    "ToyMarket": {"lead": musicbox, "lead_oct": 1, "chords": bell, "counter": None, "drums": ("shaker",)},
    # Slime Lab: bouncy wobbly synth lead, bubbly.
    "SlimeLab": {"lead": wobble, "lead_oct": 0, "chords": marimba, "counter": None, "drums": ("kick", "shaker")},
    # Volcano: deeper and drummier: pluck lead an octave down, toms.
    "Volcano": {"lead": pluck, "lead_oct": -1, "chords": marimba, "counter": None, "drums": ("kick", "tom", "clap")},
}


def add(buf, sig, t, gain):
    i = int(SR * t) % len(buf)
    j = i + len(sig)
    if j <= len(buf):
        buf[i:j] += gain * sig
    else:  # wrap around: keeps the loop seamless
        k = len(buf) - i
        buf[i:] += gain * sig[:k]
        buf[: j - len(buf)] += gain * sig[k:]


def render(arr):
    buf = np.zeros(int(SR * LOOP))
    for n, o, s, d in MELODY:
        add(buf, arr["lead"](hz(n, o + arr["lead_oct"]), d * BEAT), s * BEAT, 0.55)
    if arr["counter"]:
        for bar in range(BARS):
            if bar % 2 == 1:
                root, tones = CHORDS[bar]
                add(buf, arr["counter"](hz(tones[-1], 6), 2 * BEAT), (bar * 4 + 3.5) * BEAT, 0.12)
    for bar, (root, tones) in enumerate(CHORDS):
        start = bar * 4 * BEAT
        add(buf, bass(hz(root, 2), 1.8 * BEAT), start, 0.55)
        add(buf, bass(hz(root, 2), 1.8 * BEAT), start + 2 * BEAT, 0.45)
        for beat in (1, 3):
            for k, tone in enumerate(tones):
                add(buf, arr["chords"](hz(tone, 4), BEAT), start + (beat + 0.02 * k) * BEAT, 0.13)
        for beat in range(4):
            if "kick" in arr["drums"] and beat in (0, 2):
                add(buf, kick(), start + beat * BEAT, 0.6)
            if "tom" in arr["drums"] and beat == 3:
                add(buf, tom(), start + (beat + 0.5) * BEAT, 0.35)
            if "clap" in arr["drums"] and beat in (1, 3):
                add(buf, clap(), start + beat * BEAT, 0.35)
            if "shaker" in arr["drums"]:
                add(buf, shaker(), start + beat * BEAT, 0.5)
                add(buf, shaker(), start + (beat + 0.5) * BEAT, 0.3)
    # Small room, then level: every version at the same loudness.
    wet = buf.copy()
    for delay, g in ((0.029, 0.4), (0.051, 0.3), (0.083, 0.2)):
        wet += 0.25 * g * np.roll(buf, int(SR * delay))
    wet = lp(wet, 9000)
    rms = np.sqrt(np.mean(wet ** 2))
    wet *= (10 ** (-20 / 20)) / rms
    peak = np.max(np.abs(wet))
    if peak > 0.89:
        wet *= 0.89 / peak
    return wet


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    preview = []
    for zone, arr in ARRANGEMENTS.items():
        x = render(arr)
        wav = OUT / f"music.{zone}.wav"
        wavfile.write(wav, SR, (x * 32767).astype(np.int16))
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", str(wav), "-c:a", "libvorbis", "-q:a", "6",
                        str(OUT / f"music.{zone}.ogg")], check=True)
        wav.unlink()
        preview.append(x[: int(SR * 16 * BEAT)] if zone != "Plaza" else x)
        print(f"music.{zone}: {len(x) / SR:.1f}s")
    tmp = OUT / "muzik-onizleme.wav"
    wavfile.write(tmp, SR, (np.concatenate(preview) * 32767).astype(np.int16))
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", str(tmp), "-b:a", "160k", str(OUT / "muzik-onizleme.mp3")], check=True)
    tmp.unlink()


if __name__ == "__main__":
    main()
