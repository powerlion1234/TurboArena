"""Erzeugt Sounds (audio/*.wav) und das App-Icon (icon.png) komplett aus Code.
Aufruf im Projektordner: python3 tools/gen_assets.py
"""
import os
import wave

import numpy as np
from PIL import Image, ImageDraw

SR = 22050
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OUT = os.path.join(ROOT, "audio")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(7)


def save(name, x, vol=0.8):
    x = np.asarray(x, dtype=np.float64)
    peak = float(np.max(np.abs(x))) or 1.0
    x = x / peak * vol
    pcm = (np.clip(x, -1, 1) * 32767).astype("<i2")
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


def osc(ph, kind):
    if kind == "sine":
        return np.sin(ph)
    if kind == "square":
        return np.sign(np.sin(ph))
    if kind == "saw":
        return 2 * ((ph / (2 * np.pi)) % 1) - 1
    if kind == "tri":
        return 2 * np.abs(2 * ((ph / (2 * np.pi)) % 1) - 1) - 1
    raise ValueError(kind)


def sweep(f0, f1, dur, kind="sine"):
    n = int(SR * dur)
    f = np.linspace(f0, f1, n)
    ph = 2 * np.pi * np.cumsum(f) / SR
    return osc(ph, kind)


def decay(n, k):
    return np.exp(-k * np.arange(n) / SR)


def noise(n):
    return rng.uniform(-1, 1, n)


def mtof(m):
    return 440.0 * 2 ** ((m - 69) / 12.0)


def note(freq, dur, kind="tri", k=6.0):
    n = int(SR * dur)
    ph = 2 * np.pi * freq * np.arange(n) / SR
    return osc(ph, kind) * decay(n, k)


# ---------------- Effekte ----------------
n = int(SR * 0.14)
save("shoot", sweep(1100, 260, 0.14, "square") * 0.5 * decay(n, 22) + noise(n) * 0.25 * decay(n, 40))

n = int(SR * 0.14)
save("hit", sweep(190, 55, 0.14) * decay(n, 28) + noise(n) * 0.35 * decay(n, 45))

n = int(SR * 0.24)
save("hurt", sweep(280, 80, 0.24, "saw") * decay(n, 10))

n = int(SR * 0.55)
s = sweep(200, 1500, 0.55, "saw") * np.linspace(0.3, 1, n) * np.minimum(1, np.linspace(6, 0, n))
s = s + 0.5 * np.roll(s, int(SR * 0.08))
save("super", s)

arp = np.concatenate([note(f, 0.08, "tri", 10) for f in (660, 880, 1320)])
save("pickup", arp)

n = int(SR * 0.05)
save("click", sweep(1500, 900, 0.05, "square") * decay(n, 60))

win = np.concatenate([note(mtof(m), 0.14, "square", 5) * 0.6 for m in (72, 76, 79)])
chord = sum(note(mtof(m), 0.7, "tri", 3) for m in (72, 76, 79, 84))
save("win", np.concatenate([win, chord]))

n = int(SR * 0.7)
t = np.arange(n) / SR
save("lose", sweep(420, 110, 0.7, "saw") * decay(n, 3) * (1 + 0.3 * np.sin(2 * np.pi * 8 * t)))

n = int(SR * 0.22)
save("crate", noise(n) * decay(n, 24) * 0.7 + sweep(160, 70, 0.22) * decay(n, 18))

n = int(SR * 0.6)
save("slam", sweep(95, 26, 0.6) * decay(n, 5) + noise(n) * decay(n, 12) * 0.5)

# ---------------- Musik ----------------
BPM = 124
STEP = 60.0 / BPM / 4.0  # 16tel
bars = [(57, "m"), (53, "M"), (48, "M"), (55, "M"), (57, "m"), (53, "M"), (55, "M"), (52, "M")]
total = int(SR * STEP * 16 * len(bars))
mix = np.zeros(total + SR)


def put(sig, start_step, gain):
    i = int(SR * STEP * start_step)
    j = min(len(mix), i + len(sig))
    mix[i:j] += sig[: j - i] * gain


for b, (root, q) in enumerate(bars):
    third = 3 if q == "m" else 4
    tones = [root + 12, root + 12 + third, root + 12 + 7, root + 24]
    base = b * 16
    for st in (0, 4, 8, 12):
        put(sweep(160, 42, 0.14) * decay(int(SR * 0.14), 22), base + st, 0.9)
    for st in (4, 12):
        nn = int(SR * 0.16)
        put((noise(nn) * 0.6 + note(190, 0.16, "tri", 20) * 0.4) * decay(nn, 28), base + st, 0.55)
    for st in range(1, 16, 2):
        nn = int(SR * 0.05)
        hat = np.diff(noise(nn + 1)) * decay(nn, 90)
        put(hat, base + st, 0.28)
    for st in (0, 3, 6, 8, 11, 14):
        put(note(mtof(root - 12), STEP * 2.4, "tri", 5) * 0.8, base + st, 0.55)
    seq = [0, 1, 2, 3, 2, 1, 2, 1]
    for i, idx in enumerate(seq):
        put(note(mtof(tones[idx]), STEP * 2, "square", 9), base + i * 2, 0.16)

save("music", mix[:total], 0.55)

# ---------------- Icon ----------------
S = 1024
img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
bg = Image.new("RGBA", (S, S))
px = bg.load()
for y in range(S):
    k = y / (S - 1)
    c = (int(70 - 30 * k), int(45 + 90 * k), int(170 + 50 * k), 255)
    for x in range(S):
        px[x, y] = c
mask = Image.new("L", (S, S), 0)
ImageDraw.Draw(mask).rounded_rectangle((0, 0, S - 1, S - 1), radius=210, fill=255)
img.paste(bg, (0, 0), mask)
d = ImageDraw.Draw(img)
d.ellipse((150, 150, 874, 874), outline=(255, 255, 255, 70), width=26)
bolt = [(600, 110), (250, 560), (470, 560), (390, 915), (790, 410), (560, 410)]
shadow = [(x + 18, y + 22) for x, y in bolt]
d.polygon(shadow, fill=(10, 5, 35, 120))
d.polygon(bolt, fill=(255, 213, 51, 255), outline=(25, 10, 60, 255))
d.line(bolt + [bolt[0]], fill=(25, 10, 60, 255), width=34, joint="curve")
d.polygon([(585, 190), (360, 520), (470, 520)], fill=(255, 245, 170, 255))
img = img.resize((512, 512), Image.LANCZOS)
img.save(os.path.join(ROOT, "icon.png"))
print("assets ok")
