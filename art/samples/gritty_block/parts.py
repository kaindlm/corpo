"""Pieces shared by the blocks between High and Slums. Each of those scripts calls run()."""

import math
import sys

import ads
import block as b
import numpy as np
import high as u
from block import UP, X, Z, box, cable, dice, lathe, quad, rod, sheet

LEFT, BACK, RIGHT = (np.array(p, dtype=float) for p in ((15, 0, 31), (15, 0, 15), (31, 0, 15)))
GROUND = 0.17
# Letters drawn as bent glass tubes, on a grid 2 wide and 4 high.
LETTERS = {
    "A": "00-13-14-04 14-24-23-20 02-22", "B": "00-04-14-23-12-02 12-21-10-00", "C": "24-04-00-20",
    "D": "00-04-14-23-21-10-00", "E": "24-04-00-20 02-12", "F": "24-04-00 02-12", "G": "24-04-00-20-22-12",
    "H": "00-04 20-24 02-22", "I": "10-14", "K": "00-04 24-02-20", "L": "04-00-20", "M": "00-04-12-24-20",
    "N": "00-04-20-24", "O": "00-04-24-20-00", "P": "00-04-24-22-02", "R": "00-04-24-22-02 12-20",
    "S": "24-04-02-22-20-00", "T": "04-24 14-10", "U": "04-00-20-24", "V": "04-10-24", "W": "04-00-12-20-24",
    "Y": "04-12-24 12-10",
}  # fmt: skip


def neon(words, at, side, color, tall=1.1, upright=True, backing=True, dead=0.0, width=0.09):
    """Tube lettering. Upright signs stick out of the wall and read downwards."""
    at = np.array(at, dtype=float)
    along, out = (X, Z) if side else (-Z, X)
    pale = tuple(0.55 * c + 0.45 for c in color)
    glow = tuple(c * 9 for c in color)
    count, step = len(words), tall * (1.22 if upright else 0.72)
    for i, letter in enumerate(words):
        if letter == " ":
            continue
        far = (i - (count - 1) / 2) * step
        middle = at + (-UP * far if upright else along * far)
        lit = dice.random() >= dead
        for stroke in LETTERS[letter].split():
            spots = [
                middle + along * (int(p[0]) - 1) * tall * 0.25 + UP * (int(p[1]) - 2) * tall * 0.23 + out * 0.2
                for p in stroke.split("-")
            ]
            for p, q in zip(spots, spots[1:]):
                if lit:
                    rod("light", p, q, width, pale, 5, glow=glow)
                else:
                    rod("metal", p, q, 0.07, (0.3, 0.3, 0.3))
    if backing:
        long = count * step + 0.25
        size = along * 0 + np.abs(along) * (tall * 0.95 if upright else long) + np.abs(out) * 0.22
        size = size + UP * (long if upright else tall * 1.3)
        box("metal", size, at, (0.12, 0.12, 0.13), cell=1.5)


def balcony(at, along, out, wide, deep=1.2, color=(0.3, 0.3, 0.3), plants=0.5):
    """A plain balcony that someone looks after."""
    box("concrete", np.abs(along) * wide + np.abs(out) * deep + UP * 0.16, at + out * deep / 2, cell=1.2)
    front = at + out * (deep - 0.05)
    for i in range(round(wide / 0.4) + 1):
        foot = front + along * (i * wide / round(wide / 0.4) - wide / 2)
        rod("metal", foot, foot + UP, 0.035, color)
    ends = [front + along * s * wide / 2 + UP for s in (-1, 1)]
    rod("metal", *ends, 0.06, color)
    for end in ends:
        rod("metal", end, end - out * deep, 0.06, color)
    if dice.random() < plants:
        a, c = (front - out * 0.25 + along * s * wide * 0.35 + UP * 0.08 for s in (-1, 1))
        u.hedge(a, c, 0.6, 0.35)
    if dice.random() < 0.5:
        box("cloth", (0.5, 0.5, 0.5), at + out * 0.5 + along * dice.uniform(-0.3, 0.3) * wide + UP * 0.33, (0.7, 0.6, 0.5))


def balconies(at, wide, floors, spots, every=1, skip=0.0, **changes):
    """Rows of balconies on both sides the camera sees. spots are shares of the wall's width."""
    for along, out in ((X, Z), (-Z, X)):
        for floor in range(0, floors, every):
            for spot in spots:
                if dice.random() < skip:
                    continue
                place = at + out * wide / 2 + along * (spot - 0.5) * wide + UP * (3 * floor + 0.15)
                balcony(place, along, out, changes.get("long", 2.4), color=changes.get("color", (0.3, 0.3, 0.3)), plants=changes.get("plants", 0.5))


def ground_floor(at, wide, deep, kind, **changes):
    """Fills the street level of a building on the two sides the camera sees, 4.5 metres high."""
    for along, out, long, corner in (
        (X, Z, wide, (-wide / 2, 0, deep / 2)), (-Z, X, deep, (wide / 2, 0, deep / 2)),
    ):  # fmt: skip
        kind(at + corner, along, out, long, **changes)
    y = np.array([0, 4.5, 0])
    w, d = wide / 2, deep / 2
    sheet("roof", at + y + (-w, 0, d), at + y + (w, 0, d), at + y + (w, 0, -d), at + y + (-w, 0, -d), 2)
    for a, c in (((-w, 0, -d), (-w, 0, d)), ((w, 0, -d), (-w, 0, -d))):
        a, c = at + a, at + c
        sheet("concrete", a, c, c + y, a + y, 3)


def string_lights(a, c, sag=0.7, color=b.WARM, count=12):
    for p in cable(a, c, sag, 0.03, count)[1:-1]:
        rod("light", p, p - UP * 0.14, 0.11, color, 5, glow=tuple(k * 26 for k in color))


def table(at, parasol=None):
    at = np.array(at, dtype=float)
    lathe("metal", [(0.05, 0), (0.05, 0.72), (0.45, 0.74), (0, 0.76)], at, 10, (0.5, 0.45, 0.4))
    for i in range(3):
        t = i * 2.1 + dice.random()
        box("metal", (0.4, 0.45, 0.4), at + (0.8 * math.cos(t), 0.23, 0.8 * math.sin(t)), (0.35, 0.3, 0.28), t, cell=9)
    if parasol:
        rod("metal", at, at + UP * 2.4, 0.05)
        lathe("cloth", [(1.3, 2.05), (0, 2.6)], at, 8, parasol)


def cart(at, color, side=X, steam=True):
    """A food cart with an awning, a lit counter and a pot on the boil."""
    at = np.array(at, dtype=float)
    out = Z if side is X else X
    size = np.abs(side) * 2.2 + np.abs(out) * 1.0
    box("metal", size + UP * 0.9, at + UP * 0.75, color, cell=0.7)
    for s in (-0.7, 0.7):
        hub = at + side * s + UP * 0.32
        rod("metal", hub - out * 0.55, hub + out * 0.55, 0.62, (0.06, 0.06, 0.06), 12)
        rod("metal", at + side * s * 1.45 + out * 0.45 + UP * 1.2, at + side * s * 1.45 + out * 0.45 + UP * 2.3, 0.05)
        rod("metal", at + side * s * 1.45 - out * 0.45 + UP * 1.2, at + side * s * 1.45 - out * 0.45 + UP * 2.4, 0.05)
    corner = at - side * 1.25 - out * 0.7 + UP * 2.5
    b.drape(corner, side * 2.5, out * 1.5 - UP * 0.25, tuple(min(1, c * 1.6) for c in color), 0.05)
    box("light", np.abs(side) * 1.9 + np.abs(out) * 0.06 + UP * 0.08, at + out * 0.4 + UP * 2.2, b.WARM, glow=tuple(c * 40 for c in b.WARM))
    if steam:
        lathe("metal", [(0.28, 0), (0.3, 0.35), (0.2, 0.36)], at + UP * 1.2 + side * 0.5, 10, (0.6, 0.6, 0.6))
    b.person(at - out * 0.9)
    for i in range(dice.randint(2, 4)):
        b.person(at + out * (1.1 + i * 0.75) + side * dice.uniform(-0.3, 0.3), dice.choice(b.UMBRELLAS))


def solar(at, wide, deep):
    at = np.array(at, dtype=float)
    for i in range(int(deep / 1.5)):
        z = -deep / 2 + 1.5 * i + 0.7
        a = at + (-wide / 2, 0.25, z + 0.55)
        c = at + (wide / 2, 0.85, z - 0.45)
        quad("metal", a, (c[0], a[1], a[2]), c, (a[0], c[1], c[2]), (0.05, 0.08, 0.16))
        rod("metal", (a[0], c[1] - 0.03, c[2]), (c[0], c[1] - 0.03, c[2]), 0.06, (0.6, 0.6, 0.6))
        for x in (-0.45, 0, 0.45):
            rod("metal", at + (x * wide, 0, z - 0.45), at + (x * wide, 0.85, z - 0.45), 0.06)


def billboard(at, wide, which, side=False, legs=4.5, color=(0.4, 0.32, 0.28)):
    """A wide ad on steel legs. at is the middle of the picture."""
    at = np.array(at, dtype=float)
    along, out = (X, Z) if side else (-Z, X)
    b.sign(dict(at=at, size=(wide, wide / 2, 1), side=side, wide=True, which=which, scroll=0))
    for s in (-0.38, 0, 0.38):
        top = at + along * wide * s - out * 0.5
        rod("metal", top - UP * (wide / 4 + legs), top + UP * wide / 4, 0.2, color)
        rod("metal", top - UP * (wide / 4 + legs) - out * 2.4, top + UP * wide / 8, 0.13, color)


def tall_ad(at, wide, high, which, side, scroll=0.0):
    b.sign(dict(at=np.array(at, dtype=float), size=(wide, high, 1), side=side, wide=False, which=which, scroll=scroll))


def wide_ad(at, wide, which, side):
    b.sign(dict(at=np.array(at, dtype=float), size=(wide, wide / 2, 1), side=side, wide=True, which=which, scroll=0))


def traffic(cars):
    """Each car: x, z, direction (+x, -x, +z or -z), color, and van if it is one."""
    for x, z, way, tint, *van in cars:
        b.car(np.array([x, 0, z], dtype=float), way[1] == "x", 1 if way[0] == "+" else -1, tint, bool(van))


def crowd(count, umbrellas=None, y=GROUND):
    """People on the two sidewalks that face the camera."""
    for _ in range(count):
        near, far = dice.uniform(38.5, 39.3), dice.uniform(7.5, 38)
        spot = (far, y, near) if dice.random() < 0.5 else (near, y, far)
        b.person(np.array(spot), dice.choice(umbrellas or b.UMBRELLAS))


def run(level, build, swaps, seed):
    b.swaps.clear()
    b.swaps.update(swaps)
    b.SIGN_LIGHT = ads.light(level)
    dice.seed(seed)
    build()
    print(level, sum(len(q) for q in b.quads.values()) * 2, "triangles to light")
    b.write(*b.bake(int(sys.argv[1]) if len(sys.argv) > 1 else 96), level)
