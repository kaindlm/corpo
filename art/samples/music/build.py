"""Makes three 30-second loops in different moods for Matt to compare.

Run: python art/samples/music/build.py
Writes calm.wav, tense.wav and hold_music.wav to build/music/. Everything is synthesized here.
Notes and echoes that pass the end wrap around to the start, so the loops have no seam.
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


def flute(freq, count):
    t = np.arange(count) / RATE
    wobble = 0.006 * np.sin(2 * np.pi * 5.2 * t) * np.minimum(1, t / 0.4)
    phase = 2 * np.pi * freq * (t + np.cumsum(wobble) / RATE)
    tone = np.sin(phase) + 0.28 * np.sin(2 * phase) + 0.07 * np.sin(3 * phase)
    return tone * envelope(count, 0.05, 0.08)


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

    def add(self, sound, beat, level, pan=0.0, send=0.2, duck=None):
        """Mixes a sound in at a beat. Pan runs from -1 to 1."""
        start = int(round(beat * self.beat * RATE))
        places = (start + np.arange(len(sound))) % LENGTH
        angle = (pan + 1) * np.pi / 4
        stereo = level * sound[:, None] * np.array([np.cos(angle), np.sin(angle)]) * 1.414
        if duck is not None:
            stereo = stereo * duck[places][:, None]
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


def tense():
    """A driving pulse for wars and takeovers, at 112 beats a minute."""
    track = Track(14, 2)
    roots = ["E", "E", "C", "D", "E", "E", "G", "F#", "E", "E", "C", "D", "A", "B"]
    fifths = {"E": "B", "C": "G", "D": "A", "G": "D", "F#": "C#", "A": "E", "B": "F#"}
    since_kick = (np.arange(LENGTH) / RATE) % track.beat
    duck = 1 - 0.7 * np.exp(-since_kick / 0.09)
    for bar, root in enumerate(roots):
        start = bar * 4
        octave = 1 if root in "GAB" else 2
        for step in range(16):
            up = step % 8 in (3, 6)
            note = pitch(f"{root}{octave}") * (2 if up else 1)
            open_up = 500 + 900 * (0.5 - 0.5 * np.cos(2 * np.pi * (bar * 16 + step) / 224))
            sound = saw(note, track.samples(0.24), open_up, (-6, 6), 0.9)
            sound *= envelope(len(sound), 0.003, 0.02)
            track.add(sound, start + step / 4, 0.42, 0, 0.04, duck)
        for j, note in enumerate((f"{root}3", f"{fifths[root]}3", f"{root}4")):
            sound = saw(pitch(note), track.samples(4.2), 1300, (-12, 0, 11))
            sound *= envelope(len(sound), 0.05, 0.3)
            track.add(sound, start, 0.13, (-0.6, 0.0, 0.6)[j], 0.4, duck)
        for beat in range(4):
            track.add(kick(), start + beat, 0.62, 0, 0.02)
            track.add(noise(track.rng, 0.1, 7000, 14000, 0.025), start + beat + 0.5, 0.13, 0.2, 0.1)
            for quarter in (0.25, 0.75):
                hat = noise(track.rng, 0.05, 8000, 14000, 0.012)
                track.add(hat, start + beat + quarter, 0.06, -0.3, 0.1)
        for beat in (1, 3):
            track.add(noise(track.rng, 0.35, 500, 7000, 0.08), start + beat, 0.3, 0, 0.5)
    melody = "B4:3 A4:1 G4:3 F#4:1 E4:4 F#4:2 A4:2 B4:3 D5:1 E5:3 D5:1 B4:4 A4:4"
    beat = 16
    for part in (melody + " A4:2 C5:2 B4:2 D#5:2").split():
        note, length = part.split(":")
        sound = saw(pitch(note), track.samples(float(length)), 2200, (-7, 7))
        sound *= envelope(len(sound), 0.02, 0.12)
        track.add(sound, beat, 0.15, 0.1, 0.6)
        track.add(sound, beat + 0.75, 0.05, -0.5, 0.6)
        beat += float(length)
    return track.finish(1.6, 0.14)


def hold_music():
    """Cheerful bossa nova for being on hold with your landlord, at 128 beats a minute."""
    track = Track(16, 3)
    chords = {
        "Fmaj7": ("F2", "C3", "E4 A4 C5"),
        "Gm7": ("G2", "D3", "F4 Bb4 D5"),
        "C7": ("C2", "G2", "E4 Bb4 D5"),
        "Am7": ("A2", "E2", "E4 G4 C5"),
        "D7": ("D2", "A2", "F#4 C5 E5"),
        "Bbmaj7": ("Bb2", "F2", "D4 A4 C5"),
        "Bbm6": ("Bb2", "F2", "Db4 G4 Bb4"),
    }
    order = "Fmaj7 Fmaj7 Gm7 C7 Fmaj7 D7 Gm7 C7 Bbmaj7 Bbm6 Am7 D7 Gm7 C7 Fmaj7 C7".split()
    for bar, name in enumerate(order):
        root, fifth, notes = chords[name]
        start = bar * 4
        for beat, note, length in ((0, root, 1.4), (1.5, fifth, 0.5), (2, fifth, 1.4), (3.5, root, 0.5)):
            sound = saw(pitch(note), track.samples(length), 330, (0,), 1.6)
            track.add(sound * envelope(len(sound), 0.008, 0.05), start + beat, 0.42, 0, 0.05)
        hits = (0, 1.5, 3) if bar % 2 == 0 else (0.5, 2, 3.5)
        for beat in hits:
            for j, note in enumerate(notes.split()):
                sound = electric_piano(pitch(note), track.samples(1.1))
                track.add(sound, start + beat, 0.12, (-0.5, -0.2, -0.35)[j], 0.25)
        for eighth in range(8):
            shaker = noise(track.rng, 0.07, 6000, 12000, 0.02)
            track.add(shaker, start + eighth / 2, 0.075 if eighth % 2 else 0.045, 0.5, 0.15)
        for beat in (0, 1.5, 3) if bar % 2 == 0 else (1, 2.5):
            t = np.arange(int(0.05 * RATE)) / RATE
            click = np.sin(2 * np.pi * 1750 * t) * np.exp(-t / 0.009)
            track.add(click, start + beat, 0.16, 0.35, 0.3)
        for beat in (0, 2):
            track.add(kick(55, 60, 0.09), start + beat, 0.26, 0, 0.02)
    melody = (
        "A4:1.5 C5:.5 E5:1 D5:1 C5:3 -:1 D5:1.5 Bb4:.5 G4:1 Bb4:1 E5:2.5 D5:.5 C5:1 "
        "A4:1.5 C5:.5 F5:1 E5:1 F#5:3 -:1 G5:1.5 F5:.5 D5:1 Bb4:1 C5:2 E4:1 G4:1 "
        "D5:1.5 F5:.5 A5:1 G5:1 F5:1.5 Db5:.5 Bb4:2 C5:1.5 E5:.5 G5:1 E5:1 F#5:2 D5:1 C5:1 "
        "Bb4:1.5 D5:.5 F5:1 D5:1 E5:1.5 C5:.5 Bb4:1 G4:1 A4:3.5 -:.5 -:2 G4:1 Bb4:1"
    )
    beat = 0
    for part in melody.split():
        note, length = part.split(":")
        length = float(length)
        if note != "-":
            track.add(flute(pitch(note), track.samples(length * 0.94)), beat, 0.21, 0.15, 0.35)
        beat += length
    assert beat == 64, beat
    return track.finish(1.3, 0.135)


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
    save("tense", tense())
    save("hold_music", hold_music())
