#!/usr/bin/env python3
"""Synthesises the small UI/ambience sounds used by HINDERBLOB
(jump, coin, click, respawn, whoosh and the wind loop).

The boing (bounce pads), impact, applause, "yeah" and "yohoo" sounds are the project
owner's own recordings (assets/audio/*.ogg) and are not generated here. Run:

    python3 tools/gen_audio.py

and the WAV files are written to assets/audio/.
"""
import os
import struct
import wave

import numpy as np

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")
rng = np.random.default_rng(1234)


# --------------------------------------------------------------------------- helpers
def write_wav(name, data, loop=False):
    data = np.asarray(data, dtype=np.float64)
    peak = np.max(np.abs(data)) or 1.0
    data = data / peak * 0.89
    pcm = (data * 32767).astype("<i2")
    path = os.path.join(OUT, name)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    if loop:
        # Append a RIFF "smpl" chunk with a forward loop over the whole file.
        # Godot's WAV importer ("Detect From WAV") picks this up automatically.
        n = len(pcm)
        smpl = struct.pack(
            "<9I", 0, 0, int(1e9 / SR), 60, 0, 0, 0, 1, 0
        ) + struct.pack("<6I", 0, 0, 0, n - 1, 0, 0)
        with open(path, "rb") as f:
            raw = bytearray(f.read())
        raw += b"smpl" + struct.pack("<I", len(smpl)) + smpl
        struct.pack_into("<I", raw, 4, len(raw) - 8)
        with open(path, "wb") as f:
            f.write(raw)
    print("wrote", name, f"{len(pcm) / SR:.2f}s")


def t_axis(seconds):
    return np.arange(int(seconds * SR)) / SR


def osc(freq_curve):
    """Sine oscillator following a per-sample frequency curve."""
    phase = 2 * np.pi * np.cumsum(freq_curve) / SR
    return phase


def one_pole_lp(x, cutoff):
    """Simple one pole low-pass; cutoff may be scalar or per-sample array."""
    cutoff = np.broadcast_to(np.asarray(cutoff, dtype=np.float64), x.shape)
    a = 1.0 - np.exp(-2 * np.pi * cutoff / SR)
    y = np.empty_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc += a[i] * (x[i] - acc)
        y[i] = acc
    return y


def resonator(x, freq, bw):
    """Two pole resonator (band-pass). freq/bw may be per-sample arrays."""
    freq = np.broadcast_to(np.asarray(freq, dtype=np.float64), x.shape)
    bw = np.broadcast_to(np.asarray(bw, dtype=np.float64), x.shape)
    r = np.exp(-np.pi * bw / SR)
    c1 = 2 * r * np.cos(2 * np.pi * freq / SR)
    c2 = -r * r
    g = 1 - r
    y = np.zeros_like(x)
    y1 = y2 = 0.0
    for i in range(len(x)):
        v = g[i] * x[i] + c1[i] * y1 + c2[i] * y2
        y2, y1 = y1, v
        y[i] = v
    return y


def fade(x, fin=0.003, fout=0.01):
    n_in, n_out = int(fin * SR), int(fout * SR)
    if n_in:
        x[:n_in] *= np.linspace(0, 1, n_in)
    if n_out:
        x[-n_out:] *= np.linspace(1, 0, n_out)
    return x


# --------------------------------------------------------------------------- sounds
def jump():
    """Springy cartoon jump: rising pitch with a decaying wobble."""
    t = t_axis(0.42)
    f = 170 + 330 * (1 - np.exp(-16 * t)) + 70 * np.sin(2 * np.pi * 13 * t) * np.exp(-4.5 * t)
    ph = osc(f)
    s = np.sin(ph) + 0.35 * np.sin(2 * ph) + 0.12 * np.sin(3 * ph)
    env = (1 - np.exp(-t * 400)) * np.exp(-6.0 * t)
    return fade(s * env)


def coin():
    """Bright two-note pickup chime for coins."""
    t = t_axis(0.32)
    s = np.zeros_like(t)
    for start, freq in ((0.0, 1318.5), (0.07, 1975.5)):
        tt = np.clip(t - start, 0, None)
        on = (t >= start).astype(float)
        s += on * np.exp(-11 * tt) * (np.sin(2 * np.pi * freq * tt) + 0.25 * np.sin(2 * np.pi * freq * 2.0 * tt))
    return fade(s, 0.001, 0.02)


def pop():
    """Short bubbly pop for UI clicks."""
    t = t_axis(0.09)
    f = 520 + 900 * np.exp(-35 * t)
    s = np.sin(osc(f)) * np.exp(-38 * t)
    return fade(s, 0.001, 0.01)


def respawn():
    """Quick 'bloop' when respawning at a checkpoint."""
    t = t_axis(0.3)
    f = 260 + 500 * t / 0.3
    s = np.sin(osc(f)) * np.sin(np.pi * t / 0.3) ** 0.7
    return fade(s)


def whoosh():
    """Airy whoosh for big launches (bounce pads)."""
    t = t_axis(0.45)
    n = rng.normal(0, 1, len(t))
    cut = 400 + 3000 * np.sin(np.pi * t / 0.45) ** 2
    s = one_pole_lp(n, cut) - one_pole_lp(n, 150)
    env = np.sin(np.pi * t / 0.45) ** 1.5
    return fade(s * env)


def wind():
    """Calm, seamless 10 s wind loop with slow gusts."""
    dur = 10.0
    n = int(dur * SR)
    tt = np.arange(n) / SR
    # brown-ish noise base
    white = rng.normal(0, 1, n + SR)
    # gust envelope: sum of slow sines with whole periods so the loop is seamless
    gust = (0.55 + 0.25 * np.sin(2 * np.pi * 0.1 * tt + 0.3)
            + 0.15 * np.sin(2 * np.pi * 0.3 * tt + 1.7)
            + 0.08 * np.sin(2 * np.pi * 0.7 * tt + 0.4))
    cut = 220 + 520 * gust
    body = one_pole_lp(white[:n], 4000)
    low = one_pole_lp(one_pole_lp(body, cut), cut)
    whistle = resonator(white[:n], 650 + 250 * gust, 120) * 0.25
    s = low + whistle * gust
    s *= 0.6 + 0.4 * gust
    # make loop seamless by crossfading the tail into the head
    xf = int(1.0 * SR)
    tail = s[-xf:].copy()
    ramp = np.linspace(0, 1, xf)
    s[:xf] = s[:xf] * ramp + tail * (1 - ramp)
    s = s[: n - xf]
    return s


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    write_wav("jump.wav", jump())
    write_wav("coin.wav", coin())
    write_wav("pop.wav", pop())
    write_wav("respawn.wav", respawn())
    write_wav("whoosh.wav", whoosh())
    write_wav("wind.wav", wind(), loop=True)
