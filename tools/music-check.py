#!/usr/bin/env python3
"""Rough check for a music bed under speech. Speech alone keeps dropping to near silence between words
and phrases; a music bed fills those gaps. Prints, per file, the share of 50 ms frames that sit at least
30 dB under the loud parts (high = clean speech, low = something keeps playing underneath).
Usage: music-check.py <file> [...]   (needs ffmpeg + numpy)"""
import subprocess, sys, numpy as np
for f in sys.argv[1:]:
    raw = subprocess.run(["ffmpeg","-nostdin","-v","error","-i",f,"-t","900","-ac","1","-ar","16000","-f","s16le","-"],
                         capture_output=True).stdout
    x = np.frombuffer(raw, np.int16).astype(np.float32) / 32768
    if len(x) < 16000: print(f"?\t{f}"); continue
    fr = x[: len(x)//800*800].reshape(-1, 800)
    db = 10*np.log10((fr**2).mean(1) + 1e-10)
    loud = np.percentile(db, 90)
    quiet = (db < loud - 30).mean()
    floor = np.percentile(db, 10) - loud
    print(f"{quiet:.2f}\t{floor:6.1f}dB\t{f}")
