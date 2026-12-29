"""Films the advisor saying each of its lines, one sheet of frames per line, in shades of grey.

It bends one picture, face.png: the lids slide down, the lips part, and the head floats and turns.
The game adds the corp's color. Run: python art/advisor/film.py [line ...]
Needs numpy and Pillow, which art/samples also uses.
"""

import json
import sys
from multiprocessing import Pool
from pathlib import Path

import numpy as np
from PIL import Image

HERE = Path(__file__).parent
TARGET = HERE / "../../assets/advisor"
WIDTH, HEIGHT, COLUMNS, ROWS, RATE = 348, 282, 8, 6, 15
FRAMES = COLUMNS * ROWS
# The same as in advisor.gd: when the lips start, and the frames they need to close.
FIRST_WORD, CLOSING = 0.25, 3
# What the shader takes as full light. Highlights go above it.
FILMED = 0.45
# These stay on screen until the player acts, so their last frames play back and forth.
STAYING = {"goal", "own", "price", "for_sale", "lab", "end", "war", "protest", "upgrade", "rival", "mercs", "election"}

# Every position below is in the pixels of the whole picture that face.png was cut from.
CUT = (400, 725)
FACE = np.asarray(Image.open(HERE / "face.png").convert("RGB")).astype("f") / 255 @ np.array([0.18, 0.84, 0.18], "f")
W, H = WIDTH * 2, HEIGHT * 2
LEFT, TOP, SCALE = 382, 722, 494 / W
ROW, COLUMN = np.mgrid[0:H, 0:W].astype("f")
X, Y = LEFT + COLUMN * SCALE, TOP + ROW * SCALE

LIPS = ([598, 610, 620, 630, 640, 650, 659], [970, 972, 973, 974, 973, 972, 970])
# For each eye: where the lid begins, the edge under the lashes, the lower lid, and the iris.
EYES = [
    {
        "x": [566, 575, 582, 590, 598, 605, 612],
        "top": [891, 887, 883, 882, 883, 889, 899],
        "edge": [892, 892.5, 889, 887.5, 888.5, 892.5, 899.5],
        "low": [892.5, 896.5, 899.5, 901, 901, 900.7, 900],
        "iris": 592,
    },
    {
        "x": [650, 656, 662, 672, 680, 688, 693],
        "top": [899, 892, 885, 882, 883.5, 888, 891],
        "edge": [899.5, 895, 889.5, 887.5, 889, 893, 892],
        "low": [900, 900.7, 901, 901, 900, 896, 892.5],
        "iris": 669.5,
    },
]
# How far the left brow, the right brow and the corners of the mouth go up.
MOODS = {"calm": (0, 0, 0.6), "idea": (1.2, 3.2, 1.6), "warn": (2.4, 2.4, -0.6), "pleased": (1.6, 1.6, 2.8)}


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def bump(x, y, cx, cy, sx, sy):
    return np.exp(-(((x - cx) / sx) ** 2) - ((y - cy) / sy) ** 2)


def blur(image, sigma):
    reach = int(sigma * 3) + 1
    kernel = np.exp(-(np.arange(-reach, reach + 1) ** 2) / (2 * sigma**2))
    kernel /= kernel.sum()
    for axis in (0, 1):
        image = np.apply_along_axis(np.convolve, axis, image, kernel, "same")
    return image


def sample(x, y):
    x, y = x - CUT[0], y - CUT[1]
    height, width = FACE.shape
    x, y = np.clip(x, 0, width - 1.01), np.clip(y, 0, height - 1.01)
    i, j = y.astype(int), x.astype(int)
    v, u = y - i, x - j
    above = FACE[i, j] * (1 - u) + FACE[i, j + 1] * u
    below = FACE[i + 1, j] * (1 - u) + FACE[i + 1, j + 1] * u
    return above * (1 - v) + below * v


def bend(pose):
    """For each pixel: where in the picture it comes from, the open mouth, and the teeth in it."""
    x, y = X, Y - pose["bob"]
    # The head rolls around the neck. In a turn, near parts move further than far ones.
    head = 1 - smooth(1000, 1070, y)
    roll, dx, dy = pose["roll"] * head, x - 629, y - 1035
    x, y = 629 + dx * np.cos(roll) + dy * np.sin(roll), 1035 + dy * np.cos(roll) - dx * np.sin(roll)
    near = np.sqrt(np.clip(1 - ((x - 629) / 150) ** 2 - ((y - 895) / 175) ** 2, 0, 1))
    near = near + 0.35 * bump(x, y, 631, 930, 18, 30) - 0.25
    x, y = x - pose["yaw"] * near * head, y - pose["pitch"] * near * head

    y = y + pose["left_brow"] * bump(x, y, 593, 871, 27, 10) + pose["right_brow"] * bump(x, y, 671, 871, 27, 10)
    for corner, side in ((599, -1), (659, 1)):
        pull = pose["smile"] * bump(x, y, corner, 970, 13, 11)
        x, y = x - side * pull / 2, y + pull
    x = x + (x - 629) * pose["round"] * 0.62 * bump(x, y, 629, 974, 40, 20)

    # The lips part along the line between them, and the chin follows the lower one.
    parted = pose["open"] * np.clip(1 - ((x - 629) / 29) ** 2, 0, 1) ** 0.8
    line = np.interp(x, *LIPS)
    upper, lower = line - 0.22 * parted, line + 0.78 * parted
    is_open = parted > 0.4
    mouth = smooth(0, 1.1, y - upper) * smooth(0, 1.1, lower - y) * is_open
    teeth = smooth(0.2, 1.2, y - upper) * (1 - smooth(2.2, 3.8, y - upper))
    teeth = teeth * smooth(0.25, 0.7, np.clip(1 - ((x - 629) / 29) ** 2, 0, 1) ** 0.8)
    chin = 0.55 * pose["open"] * np.exp(-(((x - 629) / 62) ** 2))
    below = smooth(line + 6, line + 22, y)
    drop = (0.78 * parted * (1 - below) + chin * below) * (1 - smooth(1022, 1062, y))
    lifted = y + 0.22 * parted * np.exp(-np.clip(upper - y, 0, None) / 9)
    between = np.where(is_open, line, y)
    y = np.where(y > lower, np.maximum(y - drop, line + 0.4), np.where(y < upper, lifted, between))

    # The lids stretch down over the eyes and take the lashes with them.
    for eye in EYES:
        top, edge, low = (np.interp(x, eye["x"], eye[part]) for part in ("top", "edge", "low"))
        inside = (x > eye["x"][0]) & (x < eye["x"][-1])
        crease = top - np.minimum(5.5, 0.6 * (low - top) + 1.5)
        new_edge = edge + pose["blink"] * np.maximum(low - edge, 0) * 0.96
        new_top = new_edge - (edge - top)
        on_eye = inside & (y > new_edge) & (y < low)
        gaze = pose["gaze"] * np.exp(-(((x - eye["iris"] - pose["gaze"]) / 9) ** 4)) * on_eye
        stretched = crease + (y - crease) * (top - crease) / np.maximum(new_top - crease, 0.1)
        on_lid, on_lashes = inside & (y > crease) & (y <= new_top), inside & (y > new_top) & (y <= new_edge)
        y = np.where(on_lid, stretched, np.where(on_lashes, y - (new_edge - edge), y))
        x = x - gaze
    return x, y, mouth, teeth


RANDOM = np.random.default_rng(5)
MOTES, WISPS = RANDOM.random((150, 5)), RANDOM.random((8, 6))


def rising_light(t):
    light, u = np.zeros((H, W)), np.linspace(0, 1, 700)
    for number, q in enumerate(WISPS):
        side = 1 if number % 2 else -1
        for strand in range(12):
            sway = np.sin(u * (4.4 + 4 * q[2]) - t * (0.5 + 0.5 * q[3]) + q[4] * 6 + strand * 0.05)
            x = W * (0.5 + side * (0.27 + 0.20 * q[0] + 0.04 * u))
            x = x + W * (0.025 + 0.05 * q[1]) * (1 + strand * 0.05) * sway * (0.3 + u)
            y = H * (1.03 - u * (0.35 + 0.45 * q[5])) + strand * 1.3
            seen = (x > 0) & (x < W - 1) & (y > 0) & (y < H - 1)
            strength = np.sin(u * np.pi) ** 1.5 * 0.10 * (1 - strand / 14)
            np.add.at(light, (y[seen].astype(int), x[seen].astype(int)), strength[seen])
    for q in MOTES:
        rise = (q[1] + t * (0.025 + 0.05 * q[2])) % 1
        x, y = int(W * q[0] + 7 * np.sin(t * 0.8 + q[3] * 6)), int(H * (1 - rise))
        if 0 <= x < W and 0 <= y < H:
            light[y, x] += 1.5 * q[4] * np.sin(rise * np.pi)
    return blur(light, 0.8) * 1.6 + blur(light, 2.5) * 2


EDGES = smooth(409, 452, X) * smooth(409, 452, 1240 - X) * (1 - smooth(H * 0.84, H * 0.995, ROW))


def draw(pose):
    x, y, mouth, teeth = bend(pose)
    light = sample(x, y) * ((x > 409) & (x < 831) & (y > 733))
    light = (light * (1 - mouth) + (0.09 + 0.38 * teeth) * mouth) * EDGES
    light = light + 0.62 * rising_light(pose["t"]) * (1 - 0.8 * np.clip(light * 3, 0, 1))
    light = light * (1 + 0.04 * np.sin(ROW / H * 2 * np.pi * 70 + pose["t"] * 5))
    light = np.clip((light + 0.18 * blur(light, 11)) * 1.45, 0, 1.3) * FILMED
    return Image.fromarray((light * 255).astype("u1")).resize((WIDTH, HEIGHT), Image.LANCZOS)


def shape(words, i):
    """How far the mouth opens for a letter, and how round it is."""
    letter = words[i].lower() if 0 <= i < len(words) else " "
    for letters, mouth in {
        "mbp": (0, 0), "a": (9, -0.1), "ei": (5.5, -0.25), "o": (8, 0.55), "uw": (4.5, 0.8), " .,’": (1, 0)
    }.items():
        if letter in letters:
            return mouth
    return 1.6, 0


def poses(words, mood, stays):
    quiet = int(FIRST_WORD * RATE + len(words) + CLOSING)
    now = dict.fromkeys(("open", "round", "left_brow", "right_brow", "gaze"), 0.0) | {"smile": 0.8}
    for frame in range(FRAMES):
        t, i = frame / RATE, int((frame / RATE - FIRST_WORD) * RATE)
        talks = frame / RATE >= FIRST_WORD and i < len(words)
        opened, rounded = 0, 0
        if talks:
            opened, rounded = np.array([0.15, 0.72, 0.15]) @ [shape(words, i + k) for k in (-1, 0, 1)]
            opened = 0 if words[i].lower() in "mbp" else opened * 1.25
        left, right, smile = MOODS[mood]
        nod = 1.6 * max(0, np.sin(t * 3.3)) * talks
        target = {
            "open": opened, "round": rounded, "smile": smile * (0.65 if talks else 1),
            "left_brow": left + nod, "right_brow": right + nod, "gaze": 1.5 if 1.5 < t < 2.3 else 0,
        }  # fmt: skip
        for part, value in target.items():
            speed = 34 if part in ("open", "round", "gaze") else 7
            now[part] += (value - now[part]) * (1 - np.exp(-speed / RATE))
        blink = np.sin(np.clip((t - 0.9) / 0.27, 0, 1) * np.pi) ** 0.7
        if stays and FRAMES - quiet > 12:
            # Closed on the last frame, so that playing back and forth makes one blink of it.
            blink = max(blink, float(smooth(FRAMES - 3.5, FRAMES - 1, frame)))
        yield now | {
            "t": t,
            "blink": blink,
            "bob": 2.6 * np.sin(t * 1.15),
            "roll": 0.016 * np.sin(t * 0.8 + 0.6) + 0.006 * talks * np.sin(t * 2.4),
            "yaw": 4.2 * np.sin(t * 0.9) + 1.2 * talks * np.sin(t * 2.1),
            "pitch": 2.2 * np.sin(t * 0.9 + 1) + 1.2 * talks * np.sin(t * 2.9),
        }


def film(line):
    name, words, mood = line
    sheet = Image.new("L", (WIDTH * COLUMNS, HEIGHT * ROWS))
    for number, pose in enumerate(poses(words, mood, name in STAYING)):
        sheet.paste(draw(pose), (number % COLUMNS * WIDTH, number // COLUMNS * HEIGHT))
    sheet.save(TARGET / f"{name}.jpg", quality=85)


if __name__ == "__main__":
    lines = json.loads((HERE / "lines.json").read_text(encoding="utf-8"))
    wanted = sys.argv[1:] or list(lines)
    with Pool() as pool:
        pool.map(film, [(name, lines[name]["words"], lines[name]["mood"]) for name in wanted], chunksize=1)
