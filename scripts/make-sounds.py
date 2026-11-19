#!/usr/bin/env python3
"""Synthesizes the game's sound effects into App/Sounds/*.wav with the standard library only.

Mono, 44.1 kHz, 16-bit. Card sounds are short bursts of filtered noise with fast envelopes; the win flourish
is a small arpeggio of bell-like tones. The output is deterministic (fixed random seed per sound), so
re-running it changes the files only when this script changes.
"""
import math
import os
import random
import struct
import wave

RATE = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "App", "Sounds")


def mix(parts, length):
    """Sums (start_seconds, samples) pairs into one buffer of `length` seconds."""
    out = [0.0] * int(RATE * length)
    for start, samples in parts:
        offset = int(RATE * start)
        for i, s in enumerate(samples):
            if offset + i < len(out):
                out[offset + i] += s
    return out


def noise_burst(rng, seconds, attack, decay, low_hz, high_hz=None, gain=1.0):
    """White noise through a one-pole low-pass (`low_hz`) and optional one-pole high-pass (`high_hz`),
    with a linear attack and exponential decay (time constant `decay`)."""
    n = int(RATE * seconds)
    lp = 1 - math.exp(-2 * math.pi * low_hz / RATE)
    hp = math.exp(-2 * math.pi * high_hz / RATE) if high_hz else 0.0
    out = []
    low = prev_in = high = 0.0
    for i in range(n):
        t = i / RATE
        x = rng.uniform(-1, 1)
        low += lp * (x - low)
        if high_hz:
            high = hp * (high + low - prev_in)
            prev_in = low
            y = high
        else:
            y = low
        env = min(1.0, t / attack) * math.exp(-t / decay)
        out.append(y * env * gain)
    return out


def tone(freq, seconds, attack, decay, gain=1.0, harmonics=((1, 1.0),), sweep=0.0):
    """Decaying sine with optional harmonics; `sweep` is the fractional pitch change over the whole tone."""
    n = int(RATE * seconds)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / RATE
        f = freq * (1 + sweep * t / seconds)
        phase += 2 * math.pi * f / RATE
        s = sum(a * math.sin(phase * h) for h, a in harmonics)
        out.append(s * min(1.0, t / attack) * math.exp(-t / decay) * gain)
    return out


def normalize(samples, peak=0.8, fade=0.004):
    top = max(abs(s) for s in samples) or 1.0
    scale = peak / top
    out = [s * scale for s in samples]
    for i in range(min(int(RATE * fade), len(out))):  # no click at the end
        out[-1 - i] *= i / (RATE * fade)
    return out


def write(name, samples):
    os.makedirs(OUT, exist_ok=True)
    path = os.path.normpath(os.path.join(OUT, name + ".wav"))
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s)) * 32767)) for s in samples))
    print(f"{path}: {os.path.getsize(path)} bytes, {len(samples) / RATE * 1000:.0f} ms")


def flip(rng):
    """A card turned over: a bright papery swish and a faint snap at the end."""
    swish = noise_burst(rng, 0.1, 0.012, 0.03, low_hz=7000, high_hz=1500, gain=0.8)
    snap = noise_burst(rng, 0.03, 0.001, 0.007, low_hz=9000, high_hz=2500, gain=0.9)
    return normalize(mix([(0.0, swish), (0.07, snap)], 0.14))


def deal(rng):
    """A few cards riffled off the deck: three swishes of falling pitch."""
    parts = []
    for i, start in enumerate((0.0, 0.07, 0.14)):
        parts.append((start, noise_burst(rng, 0.09, 0.004, 0.02, low_hz=7500 - 1200 * i, high_hz=1800, gain=0.9 - 0.12 * i)))
    return normalize(mix(parts, 0.26))


def place(rng):
    """A card landing on a pile: a short dull tap with a little body underneath."""
    tap = noise_burst(rng, 0.06, 0.0008, 0.012, low_hz=3200, high_hz=300, gain=1.0)
    body = tone(170, 0.09, 0.001, 0.025, gain=0.7, sweep=-0.3)
    return normalize(mix([(0.0, tap), (0.0, body)], 0.1))


def rejected(rng):
    """A refused move: two low, soft, falling buzzes."""
    buzz = ((1, 1.0), (2, 0.5), (3, 0.3))
    first = tone(196, 0.12, 0.004, 0.08, harmonics=buzz)
    second = tone(147, 0.16, 0.004, 0.1, harmonics=buzz)
    return normalize(mix([(0.0, first), (0.11, second)], 0.3), peak=0.6)


def win(rng):
    """A rising C major arpeggio of bell-like tones, ending on a held chord."""
    bell = ((1, 1.0), (2, 0.35), (3.01, 0.2), (4.2, 0.1))
    notes = [523.25, 659.25, 783.99, 1046.5, 1318.5]  # C5 E5 G5 C6 E6
    parts = [(0.11 * i, tone(f, 0.9, 0.004, 0.22, gain=0.55, harmonics=bell)) for i, f in enumerate(notes)]
    for f in (523.25, 783.99, 1046.5):
        parts.append((0.6, tone(f, 0.8, 0.01, 0.3, gain=0.4, harmonics=bell)))
    return normalize(mix(parts, 1.4), peak=0.75)


def main():
    for name, make in (("flip", flip), ("deal", deal), ("place", place), ("rejected", rejected), ("win", win)):
        write(name, make(random.Random(name)))


if __name__ == "__main__":
    main()
