#!/usr/bin/env python3
"""Generates all WAV sound effects for MARROW into assets/sfx/.
Pure stdlib: wave + math + struct. Run: python tools/gen_sfx.py"""
import math, wave, struct, os, random

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "sfx")
os.makedirs(OUT, exist_ok=True)
random.seed(4)


def write_wav(name, samples, peak=0.85):
    m = max(1e-9, max(abs(s) for s in samples))
    scale = peak / m
    with wave.open(os.path.join(OUT, name + ".wav"), "w") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(b"".join(
            struct.pack("<h", int(max(-1.0, min(1.0, s * scale)) * 32767))
            for s in samples))


def silence(dur):
    return [0.0] * int(SR * dur)


def mix_into(base, add, at=0.0):
    off = int(SR * at)
    need = off + len(add)
    if len(base) < need:
        base.extend([0.0] * (need - len(base)))
    for i, s in enumerate(add):
        base[off + i] += s
    return base


def env_exp(n, k):
    return [math.exp(-k * (i / SR)) for i in range(n)]


def sine(freq, dur, k=8.0, f1=None):
    n = int(SR * dur)
    f1 = f1 if f1 is not None else freq
    out = []
    ph = 0.0
    for i in range(n):
        t = i / n
        f = freq + (f1 - freq) * t
        ph += 2 * math.pi * f / SR
        out.append(math.sin(ph) * math.exp(-k * t))
    return out


def noise(dur, k=20.0, lp=0.0):
    n = int(SR * dur)
    out = []
    y = 0.0
    for i in range(n):
        t = i / n
        x = random.uniform(-1, 1)
        if lp > 0:
            y += lp * (x - y)
            x = y
        out.append(x * math.exp(-k * t))
    return out


def loopify(samples, fade=0.5):
    """Crossfade the tail into the head so the loop is seamless."""
    f = int(SR * fade)
    for i in range(f):
        a = i / f
        samples[i] = samples[i] * a + samples[len(samples) - f + i] * (1 - a)
    return samples[: len(samples) - f]


# --- sounds -----------------------------------------------------------------

def swing():
    n = noise(0.16, k=30)
    s = sine(420, 0.16, k=26, f1=110)
    return [n[i] * 0.8 + s[i] * 0.35 for i in range(len(n))]


def hit():
    n = noise(0.11, k=45)
    s = sine(170, 0.11, k=28, f1=55)
    return [n[i] * 0.7 + s[i] for i in range(len(n))]


def coin():
    out = silence(0.16)
    mix_into(out, sine(1320, 0.10, k=16), 0.0)
    mix_into(out, sine(1760, 0.10, k=18), 0.055)
    return out


def marrow():
    out = silence(0.7)
    mix_into(out, sine(520, 0.6, k=6), 0.0)
    mix_into(out, sine(780, 0.55, k=7), 0.02)
    mix_into(out, sine(1040, 0.4, k=8), 0.05)
    return out


def die():
    n = noise(0.3, k=18, lp=0.2)
    s = sine(330, 0.32, k=10, f1=70)
    return [n[i] * 0.4 + s[i] for i in range(len(n))]


def hurt():
    n = noise(0.2, k=30, lp=0.25)
    s = sine(150, 0.22, k=16, f1=70)
    return [n[i] * 0.5 + s[i] for i in range(len(n))]


def cast():
    n = int(SR * 0.25)
    out = []
    ph = 0.0
    for i in range(n):
        t = i / n
        f = 700 + 800 * t
        ph += 2 * math.pi * f / SR
        out.append(math.sin(ph) * math.exp(-10 * t) * 0.7 + random.uniform(-1, 1) * 0.08 * math.exp(-18 * t))
    return out


def roar():
    n = int(SR * 1.1)
    out = []
    y = 0.0
    ph = 0.0
    for i in range(n):
        t = i / n
        swell = math.sin(math.pi * min(1.0, t * 1.2)) ** 2
        x = random.uniform(-1, 1)
        y += 0.15 * (x - y)
        f = 160 - 120 * t
        ph += 2 * math.pi * f / SR
        out.append((y * 1.4 + math.sin(ph) * 0.8) * swell)
    return out


def horn():
    n = int(SR * 1.0)
    out = []
    for i in range(n):
        t = i / n
        env = min(1.0, t * 6.0) * math.exp(-3.0 * max(0.0, t - 0.55))
        vib = 1.0 + 0.006 * math.sin(2 * math.pi * 5.5 * t)
        v = (math.sin(2 * math.pi * 220 * vib * t)
             + 0.6 * math.sin(2 * math.pi * 277 * vib * t)
             + 0.4 * math.sin(2 * math.pi * 330 * vib * t))
        out.append(v * env * 0.5)
    return out


def boss_roar():
    n = int(SR * 1.3)
    out = []
    y = 0.0
    ph = 0.0
    for i in range(n):
        t = i / n
        env = math.sin(math.pi * min(1.0, t * 1.1)) ** 1.5
        x = random.uniform(-1, 1)
        y += 0.08 * (x - y)
        f = 82 - 30 * t + 12 * math.sin(2 * math.pi * 9 * t)
        ph += 2 * math.pi * f / SR
        out.append((y * 2.0 + math.sin(ph)) * env)
    return out


def click():
    return noise(0.035, k=140)


def potion():
    out = silence(0.45)
    for i, f in enumerate([420, 530, 660]):
        mix_into(out, sine(f, 0.16, k=18), 0.09 * i)
    return out


def bomb():
    s = sine(95, 0.9, k=4.5, f1=28)
    n = noise(0.9, k=9, lp=0.12)
    return [s[i] * 1.2 + n[i] * 0.9 for i in range(len(s))]


def round_start():
    out = silence(0.75)
    for at in (0.0, 0.28):
        s = sine(115, 0.28, k=16, f1=60)
        n = noise(0.28, k=22, lp=0.2)
        mix_into(out, [s[i] + n[i] * 0.5 for i in range(len(s))], at)
    return out


def victory():
    out = silence(1.7)
    for i, f in enumerate([392, 494, 587, 784]):
        mix_into(out, sine(f, 0.9, k=3.5), 0.14 * i)
    return out


def death():
    out = silence(2.0)
    for i, f in enumerate([311, 262, 196]):
        mix_into(out, sine(f, 1.3, k=2.2), 0.3 * i)
    return out


def build():
    out = silence(0.4)
    for at in (0.0, 0.13):
        s = sine(190, 0.14, k=26, f1=120)
        n = noise(0.14, k=50)
        mix_into(out, [s[i] + n[i] * 0.6 for i in range(len(s))], at)
    return out


def ambient():
    n = int(SR * 12)
    out = []
    for i in range(n):
        t = i / SR
        lfo1 = 0.6 + 0.4 * math.sin(2 * math.pi * 0.1 * t)
        lfo2 = 0.5 + 0.5 * math.sin(2 * math.pi * 0.25 * t + 1.3)
        v = (math.sin(2 * math.pi * 55 * t) * 0.5 * lfo1
             + math.sin(2 * math.pi * 82.5 * t + 0.5) * 0.3 * lfo2
             + math.sin(2 * math.pi * 110 * t) * 0.2
             + math.sin(2 * math.pi * 146.66 * t + 1.0) * 0.12)
        out.append(v)
    return loopify(out, 1.0)


def crowd():
    n = int(SR * 8)
    out = []
    y = 0.0
    for i in range(n):
        t = i / SR
        x = random.uniform(-1, 1)
        y += 0.06 * (x - y)
        swell = 0.7 + 0.3 * math.sin(2 * math.pi * 0.25 * t) * math.sin(2 * math.pi * 0.11 * t + 2.0)
        out.append(y * swell)
    return loopify(out, 0.8)


write_wav("swing", swing(), 0.5)
write_wav("hit", hit(), 0.8)
write_wav("coin", coin(), 0.5)
write_wav("marrow", marrow(), 0.6)
write_wav("die", die(), 0.6)
write_wav("hurt", hurt(), 0.7)
write_wav("cast", cast(), 0.45)
write_wav("roar", roar(), 0.9)
write_wav("horn", horn(), 0.7)
write_wav("boss_roar", boss_roar(), 0.9)
write_wav("click", click(), 0.4)
write_wav("potion", potion(), 0.5)
write_wav("bomb", bomb(), 0.9)
write_wav("round", round_start(), 0.8)
write_wav("victory", victory(), 0.7)
write_wav("death", death(), 0.7)
write_wav("build", build(), 0.6)
write_wav("ambient", ambient(), 0.4)
write_wav("crowd", crowd(), 0.5)
print("generated", len(os.listdir(OUT)), "files in", os.path.abspath(OUT))
