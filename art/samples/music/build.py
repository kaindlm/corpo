"""Makes the 30-second loop in the calm mood that Matt chose.

Run: python art/samples/music/build.py
Writes calm.wav to build/music/. Everything is synthesized here.
Notes and echoes that pass the end wrap around to the start, so the loop has no seam.
"""

import wave
from pathlib import Path

import numpy as np

RATE = 44100
LENGTH = 30 * RATE
OUTPUT = Path(__file__).resolve().parents[3] / "build/music"
NAMES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def pitch(note):
    """Frequency of a note such as C4, F#3 or Bb2."""
    step = NAMES[note[0]] + note.count("#") - note[1:].count("b")
    return 440 * 2 ** ((step + 12 * (int(note[-1]) + 1) - 69) / 12)


def envelope(count, attack, release, decay=None):
    t = np.arange(count) / RATE
    shape = np.minimum(1, t / attack) * np.minimum(1, (count / RATE - t) / release)
    return shape * np.exp(-t / decay) if decay else shape


def saw(freq, count, brightness, detune=(0,), decay=None):
    """A saw built from harmonics that fade above the brightness frequency, so it never aliases."""
    t = np.arange(count) / RATE
    out = np.zeros(count)
    for cents in detune:
        f = freq * 2 ** (cents / 1200)
        for n in range(1, int(min(9000, brightness * 5) / f) + 1):
            level = 1 / n / (1 + (n * f / brightness) ** 2)
            fade = np.exp(-t * n / decay) if decay else 1
            out += level * fade * np.sin(2 * np.pi * n * f * t + n * cents)
    return out / len(detune)


def electric_piano(freq, count):
    t = np.arange(count) / RATE
    bell = 0.9 * np.exp(-t / 0.25) * np.sin(2 * np.pi * freq * 14 * t) * min(1, 300 / freq) * 0.3
    body = np.sin(2 * np.pi * freq * t + 1.3 * np.exp(-t / 0.5) * np.sin(2 * np.pi * freq * t) + bell)
    return body * envelope(count, 0.004, 0.06, 0.9)


def kick(depth=48, punch=130, decay=0.16):
    t = np.arange(int(0.4 * RATE)) / RATE
    phase = 2 * np.pi * (depth * t + punch * 0.03 * (1 - np.exp(-t / 0.03)))
    return np.sin(phase) * np.exp(-t / decay) * np.minimum(1, t / 0.001)


def noise(rng, seconds, low, high, decay):
    count = int(seconds * RATE)
    spectrum = np.fft.rfft(rng.standard_normal(count))
    freqs = np.fft.rfftfreq(count, 1 / RATE)
    spectrum *= 1 / (1 + (low / np.maximum(freqs, 1)) ** 4) / (1 + (freqs / high) ** 4)
    out = np.fft.irfft(spectrum, count)
    t = np.arange(count) / RATE
    return out / np.abs(out).max() * np.exp(-t / decay) * np.minimum(1, t / 0.001)


class Track:
    def __init__(self, bars, seed):
        self.beat = 30 / (bars * 4)
        self.rng = np.random.default_rng(seed)
        self.dry = np.zeros((LENGTH, 2))
        self.wet = np.zeros((LENGTH, 2))

    def samples(self, beats):
        return int(beats * self.beat * RATE)

    def add(self, sound, beat, level, pan=0.0, send=0.2):
        """Mixes a sound in at a beat. Pan runs from -1 to 1."""
        start = int(round(beat * self.beat * RATE))
        places = (start + np.arange(len(sound))) % LENGTH
        angle = (pan + 1) * np.pi / 4
        stereo = level * sound[:, None] * np.array([np.cos(angle), np.sin(angle)]) * 1.414
        np.add.at(self.dry, places, stereo)
        np.add.at(self.wet, places, stereo * send)

    def finish(self, room=2.0, loudness=0.14):
        t = np.arange(int(room * 1.5 * RATE)) / RATE
        tail = self.rng.standard_normal((len(t), 2)) * np.exp(-t / (room / 5))[:, None]
        spectrum = np.fft.rfft(tail, LENGTH, axis=0)
        freqs = np.fft.rfftfreq(LENGTH, 1 / RATE)[:, None]
        spectrum *= 1 / (1 + (180 / np.maximum(freqs, 1)) ** 2) / (1 + (freqs / 4500) ** 2)
        spectrum /= np.sqrt((np.abs(spectrum) ** 2).mean())
        mix = self.dry + np.fft.irfft(np.fft.rfft(self.wet, axis=0) * spectrum, LENGTH, axis=0)
        mix -= mix.mean(axis=0)
        mix *= loudness / np.sqrt((mix**2).mean())
        return 0.89 * np.tanh(mix * 1.1) / np.tanh(1.1 * max(1, np.abs(mix).max()))


def calm():
    """Slow and a little lonely, at 80 beats a minute."""
    track = Track(10, 1)
    chords = [
        ("D2", "D3 A3 C4 F4"),
        ("Bb1", "Bb2 F3 A3 D4"),
        ("G1", "G2 D3 Bb3 F4"),
        ("A1", "A2 E3 G3 D4"),
        ("D2", "D3 A3 E4 F4"),
    ]
    for i, (root, notes) in enumerate(chords):
        start, beats = i * 8, 8
        for j, note in enumerate(notes.split()):
            sound = saw(pitch(note), track.samples(beats + 1.5), 750, (-9, 0, 8))
            sound *= envelope(len(sound), 1.6, 2.0)
            track.add(sound, start - 0.5, 0.12, (-0.6, 0.5, -0.25, 0.6)[j], 0.5)
        for offset, length in ((0, 3.5), (4, 2.5), (6.5, 1.5)):
            bass = saw(pitch(root), track.samples(length), 230)
            track.add(bass * envelope(len(bass), 0.02, 0.2), start + offset, 0.3, 0, 0.05)
        tones = notes.split()[1:]
        for step in range(16):
            if (step * 5 + i) % 8 in (0, 3, 5):
                note = tones[(step + i) % len(tones)]
                sound = electric_piano(pitch(note) * 2, track.samples(2))
                pan = 0.5 if step % 2 else -0.5
                track.add(sound, start + step / 2, 0.11, pan, 0.8)
                track.add(sound, start + step / 2 + 0.75, 0.045, -pan, 0.8)
    for beat in range(0, 40, 2):
        track.add(kick(44, 70, 0.2), beat, 0.32 if beat % 4 == 0 else 0.0, 0, 0.1)
        track.add(noise(track.rng, 0.12, 5000, 11000, 0.03), beat + 1, 0.05, 0.3, 0.6)
    for beat in range(2, 40, 4):
        track.add(noise(track.rng, 0.4, 900, 4500, 0.09), beat, 0.09, 0, 0.9)
    return track.finish(3.4, 0.15)


def save(name, sound):
    OUTPUT.mkdir(parents=True, exist_ok=True)
    with wave.open(str(OUTPUT / f"{name}.wav"), "wb") as handle:
        handle.setnchannels(2)
        handle.setsampwidth(2)
        handle.setframerate(RATE)
        handle.writeframes((sound * 32767).astype("<i2").tobytes())
    seam = np.abs(sound[0] - sound[-1]).max()
    usual = np.abs(np.diff(sound, axis=0)).max()
    print(f"{name}: peak {np.abs(sound).max():.2f}, seam {seam:.3f}, largest step {usual:.3f}")


if __name__ == "__main__":
    save("calm", calm())
