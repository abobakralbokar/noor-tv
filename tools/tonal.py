#!/usr/bin/env python3
# Second-stage music check: measures whether the QUIET gaps between speech are tonal (a music bed)
# or just noise/silence. Use it after tools/music-check.py flags a clip.
# flat  -> spectral flatness of the quietest frames: ~1.0 = noise/silence, low = pure tones.
# peak  -> how much the strongest bins stick out in quiet frames: high (>~300) = sustained music.
# Needs numpy (pip install numpy, e.g. in a venv). Usage: tonal.py <media-file>
import sys, subprocess, numpy as np
f = sys.argv[1]
raw = subprocess.run(
    ["ffmpeg", "-v", "quiet", "-i", f, "-t", "600", "-ac", "1", "-ar", "16000", "-f", "s16le", "-"],
    capture_output=True).stdout
a = np.frombuffer(raw, dtype=np.int16).astype(np.float32)
n = 1024
fr = a[:len(a) // n * n].reshape(-1, n)
if len(fr) == 0:
    print("flat=1.000 peak=1.0 " + f.split("/")[-1]); sys.exit()
rms = np.sqrt((fr ** 2).mean(1)) + 1e-9
q = fr[rms <= np.percentile(rms, 15)]          # quietest 15% (gaps between speech)
if len(q) == 0:
    print("flat=1.000 peak=1.0 " + f.split("/")[-1]); sys.exit()
sp = np.abs(np.fft.rfft(q * np.hanning(n), axis=1)) + 1e-9
flat = np.exp(np.log(sp).mean(1)) / sp.mean(1)   # 1 = noise, ~0 = pure tones
pk = (np.sort(sp, 1)[:, -5:].mean(1) / np.median(sp, 1))
print(f"flat={np.median(flat):.3f} peak={np.median(pk):.1f} {f.split('/')[-1]}")
