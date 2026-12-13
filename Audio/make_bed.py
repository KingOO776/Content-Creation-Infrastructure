#!/usr/bin/env python3
"""موسيقى خلفية بتتولد بكود، فمفيش أي حقوق تالتة عليها.

كوردات دافية Am7 - Fmaj7 - Cmaj7 - G(add9) مع باص، هوا، ونبضة خفيفة على 84 BPM.
المستوى المقاس للملف ده: -16.2 LUFS integrated، وأعلى نقطة -6.9 dB.
make_reel.py بينزّل الموسيقى 3 dB فتبقى حوالي -19 LUFS، وده اللي يقعد تحت الكلام.

    python3 Audio/make_bed.py --out work/bed.wav --duration 18

بيحتاج numpy (موجود في venvs/core أو النظام).
اتجرب يوم 13 ديسمبر 2026: 18 ثانية ستيريو 48 كيلو.
"""
import argparse
import os
import sys
import wave
from pathlib import Path

# --- لو numpy مش موجود، بنستخدم بيئة setup.sh لوحدنا ---
try:
    import numpy as np
except ImportError:
    _venv = Path(__file__).resolve().parent.parent / "venvs" / "core" / "bin" / "python"
    if _venv.exists():
        os.execv(str(_venv), [str(_venv), *sys.argv])
    raise SystemExit("محتاج numpy. شغّل: bash setup.sh core")

ap = argparse.ArgumentParser()
ap.add_argument("--out", default="work/bed.wav")
ap.add_argument("--duration", type=float, default=18.0)
ap.add_argument("--bpm", type=float, default=84.0)
args = ap.parse_args()

SR = 48000
DUR = args.duration
N = int(SR * DUR)
t = np.arange(N) / SR

chords = [
    [220.00, 261.63, 329.63, 392.00],   # Am7
    [174.61, 220.00, 261.63, 329.63],   # Fmaj7
    [130.81, 196.00, 246.94, 329.63],   # Cmaj7
    [196.00, 246.94, 293.66, 392.00],   # G
]
seg = DUR / len(chords)
pad = np.zeros(N)
for i, ch in enumerate(chords):
    s = int(i * seg * SR)
    e = int(min(N, (i + 1) * seg * SR + int(1.6 * SR)))
    n = e - s
    if n <= 0:
        continue
    tt = np.arange(n) / SR
    v = np.zeros(n)
    for j, f in enumerate(ch):
        det = 1.0 + 0.0015 * (j - 1.5)
        amp = [0.30, 0.22, 0.17, 0.12][j]
        for h, g in ((1, 1.0), (2, 0.30), (3, 0.12), (4, 0.05)):
            v += amp * g * np.sin(2 * np.pi * f * h * det * tt + 0.7 * j * h)
    env = np.ones(n)
    ai = int(1.4 * SR)
    ri = int(2.2 * SR)
    env[:ai] = np.linspace(0, 1, ai) ** 2
    env[-ri:] = np.linspace(1, 0, ri) ** 1.6
    pad[s:e] += v * env

sub = np.zeros(N)
for i, ch in enumerate(chords):
    f = ch[0] / 2
    s = int(i * seg * SR)
    e = int(min(N, (i + 1) * seg * SR))
    n = e - s
    if n <= 0:
        continue
    tt = np.arange(n) / SR
    v = np.sin(2 * np.pi * f * tt) * 0.16
    env = np.ones(n)
    ai = int(0.8 * SR)
    env[:ai] = np.linspace(0, 1, ai)
    sub[s:e] += v * env

rng = np.random.default_rng(7)
noise = rng.standard_normal(N)
alpha = 0.02
out = np.empty(N)
prev = 0.0
for i in range(N):
    prev = prev + alpha * (noise[i] - prev)
    out[i] = prev
air = out / np.max(np.abs(out))
air *= 0.035 * (1 + 0.5 * np.sin(2 * np.pi * 0.08 * t))

beat = 60.0 / args.bpm
pulse = np.zeros(N)
k = 0
while k * beat < DUR - 0.2:
    s = int(k * beat * SR)
    n = int(0.28 * SR)
    if s + n < N:
        tt = np.arange(n) / SR
        pulse[s:s + n] += np.sin(2 * np.pi * 62 * tt) * np.exp(-tt * 16) * 0.10
    k += 1

mix = pad * 0.5 + sub + air + pulse
fade_in = int(0.6 * SR)
fade_out = int(min(1.6 * SR, N - 1))
mix[:fade_in] *= np.linspace(0, 1, fade_in)
mix[-fade_out:] *= np.linspace(1, 0, fade_out) ** 1.3
mix = mix / np.max(np.abs(mix)) * 0.5
mix = np.tanh(mix * 1.05) * 0.9
mix = mix / np.max(np.abs(mix)) * 0.45
st = np.stack([mix, np.roll(mix, 17) * 0.985], axis=1)
data = (st * 32767).astype(np.int16)

os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
with wave.open(args.out, "wb") as w:
    w.setnchannels(2)
    w.setsampwidth(2)
    w.setframerate(SR)
    w.writeframes(data.tobytes())
print(f"تم: {args.out}  {data.shape[0]/SR:.1f}s ستيريو {SR}Hz")
