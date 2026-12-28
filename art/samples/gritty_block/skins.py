"""Builds the other looks of each income level, so that a city does not repeat the same block.

Run: python art/samples/gritty_block/skins.py <skin> [light samples per point]
SKINS lists them. The first look of each level has a script of its own, such as low.py.
"""

import json
import sys

import ads
import block as b
import high as u
import lot
import numpy as np
import parts as p
from block import UP, X, Z, dice, rod, sheet, tower
from lot import v

Y = p.GROUND
SWAPS = {
    "high": dict(metal="steel", corrugated="steel", concrete="pale", brick="stone", plaster="pale", roof="pale"),
    "high_middle": dict(metal="steel", corrugated="steel", concrete="pale", plaster="pale", roof="pale"),
    "middle": dict(metal="steel", plaster="pale", concrete="smooth"),
    "low_middle": {},
    "low": {},
    "slums": {},
}
CARS = {
    "high": [(0.09, 0.09, 0.1), (2.2, 2.1, 1.95), (0.5, 0.07, 0.08), (0.09, 0.09, 0.1)],
    "high_middle": [(0.75, 0.76, 0.78), (0.1, 0.2, 0.34), (1.6, 1.55, 1.45), (0.45, 0.1, 0.08), (0.12, 0.26, 0.2)],
    "middle": [(0.5, 0.42, 0.3), (0.2, 0.24, 0.3), (0.6, 0.6, 0.62), (0.36, 0.1, 0.08), (0.8, 0.78, 0.7), (0.2, 0.3, 0.26)],
    "low_middle": [(0.45, 0.4, 0.3), (0.2, 0.3, 0.32), (0.5, 0.2, 0.14), (0.6, 0.58, 0.5), (0.22, 0.24, 0.26)],
    "low": [(0.55, 0.42, 0.2), (0.4, 0.16, 0.13), (0.5, 0.5, 0.48), (0.22, 0.27, 0.3), (0.33, 0.34, 0.33)],
    "slums": [(0.45, 0.32, 0.25), (0.38, 0.3, 0.26), (0.3, 0.3, 0.28), (0.4, 0.22, 0.16)],
}
CROWD = {"high": 9, "high_middle": 18, "middle": 22, "low_middle": 26, "low": 28, "slums": 26}


def floor(mat, x0, z0, x1, z1, y=Y + 0.02, cell=0.9, tint=b.WHITE):
    """A flat piece of ground or roof between two corners."""
    sheet(mat, v(x0, y, z1), v(x1, y, z1), v(x1, y, z0), v(x0, y, z0), cell, tint)


def building(at, wide, deep, floors, style, ground=b.shops, extras=False, **changes):
    """A street level with floors on top. Returns the middle of the roof."""
    at = v(*at)
    p.ground_floor(at, wide + 0.4, deep + 0.4, ground, **changes)
    tower(at + UP * 4.5, (wide, deep), floors, style, extras)
    return at + UP * (4.5 + 3 * floors)


def pitched(at, wide, deep, high, tint, wall, ridge=X, mat="corrugated", end="brick", over=0.5):
    """A roof with two slopes. at is the middle of the top of the walls."""
    at = v(*at)
    cross = X + Z - ridge
    long, half = (wide, deep / 2) if ridge is X else (deep, wide / 2)
    drop = high * over / half
    peak = [at + ridge * s * (long / 2 + over) + UP * high for s in (-1, 1)]
    for s in (-1, 1):
        low = [at + ridge * t * (long / 2 + over) + cross * s * (half + over) - UP * drop for t in (-1, 1)]
        spots = [low[0], low[1], peak[1], peak[0]]
        if np.cross(spots[1] - spots[0], spots[2] - spots[0])[1] < 0:
            spots = [spots[1], spots[0], spots[3], spots[2]]
        sheet(mat, *spots, 0.9, tint)
        gable = at + ridge * s * long / 2
        a, c, top = gable - cross * half, gable + cross * half, gable + UP * high
        if np.dot(np.cross(c - a, top - a), ridge * s) < 0:
            a, c = c, a
        b.quad(end, a, c, top, top, wall)
    rod("metal", *peak, 0.16, tuple(k * 0.6 for k in tint))


def fence(a, c, high=1.3, tint=(0.2, 0.2, 0.2), step=0.4):
    a, c = v(*a), v(*c)
    count = max(1, round(np.linalg.norm(c - a) / step))
    for i in range(count + 1):
        foot = a + (c - a) * i / count
        rod("metal", foot, foot + UP * high, 0.045, tint)
    for y in (0.15, high):
        rod("metal", a + UP * y, c + UP * y, 0.06, tint)


def person(x, z, y=Y, umbrella=None):
    b.person(v(x, y, z), umbrella)


def people(count, x0, z0, x1, z1, y=Y, umbrellas=None):
    for _ in range(count):
        person(dice.uniform(x0, x1), dice.uniform(z0, z1), y, dice.choice(umbrellas or b.UMBRELLAS))


def line(a, c, color=u.SOFT, power=14, width=0.08):
    lot.line(v(*a), v(*c), color, power, width)


def surroundings(level):
    """The streets, lamps, cars and people outside the lot."""
    nice = level in ("high", "high_middle")
    b.streets("flagstone" if nice else "paving")
    for spot, out in (((39, Y, 27), X), ((39, Y, 10), X), ((9.5, Y, 39), Z), ((25.5, Y, 39), Z)):
        if level != "slums":
            (u.lamp if nice else b.lamp)(v(*spot), out)
    if level in ("low_middle", "low"):
        ends = [b.pole(v(*q)) for q in ((38.6, Y, -14), (38.6, Y, 16.5), (38.4, 0, 60))]
        for a, c in zip(ends, ends[1:]):
            for s, t in zip(a, c):
                b.cable(s, t, 1.2, 0.05, 14)
    tints = CARS[level]
    vans = level not in ("high", "slums")
    cars = [
        (dice.uniform(9, 13), 41.6, "+x"), (dice.uniform(17, 21), 41.6, "+x"), (dice.uniform(27, 32), 44.3, "+x"),
        (dice.uniform(18, 26), 49.6, "-x"), (41.6, dice.uniform(10, 14), "+z"), (41.6, dice.uniform(18, 22), "+z"),
        (44.3, dice.uniform(28, 33), "+z"), (49.4, dice.uniform(12, 20), "-z"),
    ]  # fmt: skip
    for i, (x, z, way) in enumerate(cars):
        if level == "slums" and i % 2:
            continue
        van = ("van",) if vans and i in (2, 7) else ()
        p.traffic([(x, z, way, tints[(i * 2 + dice.randint(0, 1)) % len(tints)], *van)])
    p.crowd(CROWD[level])
    if level in ("low_middle", "low", "slums"):
        for x, z in ((8, 38.8), (20.6, 38.9), (38.9, 12.5), (38.9, 22)):
            b.rubbish(v(x, Y, z), dice.randint(3, 7))


SKINS = {}


def skin(level):
    """Lists a function as one of a level's looks, under the function's name."""

    def add(build):
        SKINS[build.__name__] = (level, build)
        return build

    return add


def run(name, samples):
    level, build = SKINS[name]
    # These blocks are built in place, not around the middle of a company lot.
    lot.MIDDLE = v(0, 0, 0)
    b.swaps.clear()
    b.swaps.update(SWAPS[level])
    b.SIGN_LIGHT = ads.light(level)
    dice.seed(sum(ord(letter) for letter in name))
    surroundings(level)
    build()
    for items in b.quads.values():
        for i, (points, uv, tint, *rest) in enumerate(items):
            # Colors are saved from 0 to 1, so scale bright ones down instead of clipping their hue.
            items[i] = (points, uv, tuple(k / max(1.0, *tint) for k in tint), *rest)
    (b.FOLDER / f"{name}.json").write_text(json.dumps(lot.halos))
    print(name, sum(len(q) for q in b.quads.values()) * 2, "triangles")
    b.write(*b.bake(samples), name)


if __name__ == "__main__":
    # The skins add themselves to the SKINS of this module, not of the copy that is running.
    import skins
    import skins_high, skins_high_middle, skins_low, skins_low_middle, skins_middle, skins_slums  # noqa: E401, F401

    skins.run(sys.argv[1], int(sys.argv[2]) if len(sys.argv) > 2 else 96)
