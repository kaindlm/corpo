"""Speaks the advisor's lines, and writes down how her mouth moves with them.

For each line in assets/advisor/lines.json it makes assets/advisor/voice/<line>.ogg, or <line>_1.ogg,
<line>_2.ogg and so on if the line has several pages. {name} is her name in that file. It also puts the shapes of the
mouth in assets/advisor/lips.json. The voice is Kokoro 82M (Apache 2.0), which runs on this computer.

Run: python art/advisor/speak.py <folder with the model> [recording ...]
The folder holds onnx/model.onnx, tokenizer.json and voices/<VOICE>.bin from
https://huggingface.co/onnx-community/Kokoro-82M-v1.0-ONNX-timestamped
Needs: pip install onnxruntime soundfile phonemizer-fork espeakng-loader
"""

import json
import sys
from pathlib import Path

import espeakng_loader
import numpy as np
import onnxruntime
import phonemizer
import soundfile
from phonemizer.backend.espeak.wrapper import EspeakWrapper

HERE = Path(__file__).parent
TARGET = HERE / "../../assets/advisor"
VOICE, SPEED, RATE = "af_bella", 0.95, 24000
# Shapes of the mouth a second in lips.json. The same as in hologram.gd.
SHAPES = 30
LOUDNESS = 0.11

# espeak writes some sounds differently from the alphabet that Kokoro learned.
SOUNDS = [
    ("eɪ", "A"), ("aɪ", "I"), ("ɔɪ", "Y"), ("oʊ", "O"), ("aʊ", "W"), ("dʒ", "ʤ"), ("tʃ", "ʧ"), ("ɜː", "ɜɹ"),
    ("ɚ", "əɹ"), ("ᵻ", "ɪ"), ("ɐ", "ə"), ("r", "ɹ"), ("x", "k"), ("ː", ""), ("ʲ", ""), ("\u0303", ""), ("n\u0329", "ən"), ("l\u0329", "əl"),
]  # fmt: skip
# How far the mouth opens for a sound, and how round it gets.
MOUTHS = {
    "ɑaæI": (9, -0.1), "ɔOYW": (8, 0.5), "ʌəɜɛA": (5.5, -0.15), "iɪ": (3.8, -0.35), "uʊw": (3.6, 0.8),
    "ɹ": (3, 0.4), "ʃʒʧʤ": (2.5, 0.5), "mbp": (0, 0), "fv": (1.2, 0), "h": (3.5, 0), "jtdszɾnlkɡŋθð": (2.2, -0.1),
}  # fmt: skip


def sounds_of(words):
    EspeakWrapper.set_library(espeakng_loader.get_library_path())
    EspeakWrapper.set_data_path(espeakng_loader.get_data_path())
    spoken = phonemizer.phonemize(
        words.replace("’", "'"), language="en-us", backend="espeak", preserve_punctuation=True, with_stress=True
    ).strip()
    for theirs, ours in SOUNDS:
        spoken = spoken.replace(theirs, ours)
    return spoken


def as_hologram(voice):
    """Takes the chest out of the voice and adds a faint double and a short, bright room."""
    spectrum, pitch = np.fft.rfft(voice), np.fft.rfftfreq(len(voice), 1 / RATE)
    voice = np.fft.irfft(spectrum * pitch**2 / (pitch**2 + 130**2), len(voice))
    voice = np.append(voice, np.zeros(int(0.25 * RATE)))
    t = np.arange(len(voice))
    double = np.interp(t - RATE * (0.014 + 0.002 * np.sin(t / RATE * 2 * np.pi * 0.9)), t, voice, left=0)
    room = np.random.default_rng(3).normal(size=int(0.22 * RATE)) * np.exp(-np.arange(int(0.22 * RATE)) / (0.05 * RATE))
    room[: int(0.012 * RATE)] = 0
    size = len(voice) + len(room)
    echo = np.fft.irfft(np.fft.rfft(voice, size) * np.fft.rfft(room, size), size)[: len(voice)]
    voice = voice + 0.28 * double + 0.10 * echo * np.std(voice) / max(np.std(echo), 1e-9)
    voice = voice * LOUDNESS / np.sqrt(np.mean(voice[np.abs(voice) > 0.01] ** 2))
    return np.tanh(voice * 1.1) / 1.1


def mouth_of(sound):
    return next((mouth for sounds, mouth in MOUTHS.items() if sound in sounds), None)


def speak(model, folder, words):
    known = json.loads((folder / "tokenizer.json").read_text())["model"]["vocab"]
    sounds = sounds_of(words)
    unknown = {sound for sound in sounds if sound not in known}
    assert not unknown, f"{words}: no sound for {unknown}"
    styles = np.fromfile(folder / f"voices/{VOICE}.bin", "<f4").reshape(-1, 1, 256)
    voice, lengths = model.run(
        None,
        {
            "input_ids": np.array([[0, *(known[sound] for sound in sounds), 0]], "int64"),
            "style": styles[len(sounds)],
            "speed": np.array([SPEED], "float32"),
        },
    )
    voice, lengths = voice[0], lengths[0]
    ends = np.cumsum(lengths) / lengths.sum() * len(voice) / RATE
    loud = np.flatnonzero(np.abs(voice) > 0.01) / RATE
    first, last = max(loud[0] - 0.03, 0), loud[-1] + 0.05

    opened, rounded = np.zeros(int((last - first) * SHAPES) + 2), np.zeros(int((last - first) * SHAPES) + 2)
    time, now = first + np.arange(len(opened)) / SHAPES, (0, 0)
    for number, sound in enumerate(sounds):
        if sound in " .,!?":
            now = (0, 0) if sound != " " else now
        elif mouth := mouth_of(sound):
            now = mouth
        during = (time >= ends[number]) & (time < ends[number + 1])
        opened[during], rounded[during] = now
    closed = opened == 0
    smooth = np.array([0.2, 0.6, 0.2])
    opened, rounded = np.convolve(opened, smooth, "same"), np.convolve(rounded, smooth, "same")
    opened[closed] *= 0.3
    voice = as_hologram(voice[int(first * RATE) : int(last * RATE)])
    return voice, {
        "seconds": round(last - first, 2),
        "open": [round(float(shape), 1) for shape in opened],
        "round": [round(float(shape), 2) for shape in rounded],
    }


if __name__ == "__main__":
    source = Path(sys.argv[1])
    script = json.loads((TARGET / "lines.json").read_text(encoding="utf-8"))
    lines = {
        f"{line}_{number}" if len(pages) > 1 else line: page.replace("{name}", script["name"])
        for line, pages in script["lines"].items()
        for number, page in enumerate(pages, 1)
    }
    lips_file = TARGET / "lips.json"
    lips = json.loads(lips_file.read_text()) if lips_file.exists() else {}
    kokoro = onnxruntime.InferenceSession(source / "onnx/model.onnx", providers=["CPUExecutionProvider"])
    (TARGET / "voice").mkdir(exist_ok=True)
    for name in sys.argv[2:] or lines:
        sound, lips[name] = speak(kokoro, source, lines[name])
        soundfile.write(TARGET / f"voice/{name}.ogg", sound, RATE, format="OGG", subtype="VORBIS")
    lips = {name: lips[name] for name in lines}
    lips_file.write_text(json.dumps(lips, separators=(",", ":")).replace('},"', '},\n"') + "\n")
