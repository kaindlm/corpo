"""Builds assets/audio/placeholder_place.wav. Run: python art/audio/placeholder_place.py"""

import math
import struct
import wave
from pathlib import Path

OUTPUT = Path(__file__).resolve().parents[2] / "assets/audio/placeholder_place.wav"
RATE = 44100
SECONDS = 0.18

samples = []
for i in range(int(RATE * SECONDS)):
    t = i / RATE
    tone = math.sin(2 * math.pi * (180 - 400 * t) * t)
    samples.append(int(tone * math.exp(-22 * t) * 0.6 * 32767))

with wave.open(str(OUTPUT), "wb") as out:
    out.setnchannels(1)
    out.setsampwidth(2)
    out.setframerate(RATE)
    out.writeframes(struct.pack(f"<{len(samples)}h", *samples))
