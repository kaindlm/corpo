"""Builds the high-income block: the same lot, street and light method as block.py, but looked after.

Run: python art/samples/gritty_block/uptown.py [light samples per point]
Writes uptown.bin and the block's own ads.
"""

import importlib.util
import math
import sys

import block as b
import bpy
import numpy as np
from block import UP, X, Z, box, dice, lathe, look, quad, rod, sheet, tower, wall

b.MATERIALS.update({
    "stone": (3.2, (0.42, 0.39, 0.33)),
    "pale": (2.6, (0.46, 0.45, 0.43)),
    "slate": (2.4, (0.07, 0.07, 0.075)),
    "steel": (2.0, (0.25, 0.25, 0.25)),
    "flagstone": (3.0, (0.2, 0.19, 0.17)),
    "deck": (2.4, (0.16, 0.11, 0.07)),
    "grass": (3.0, (0.06, 0.11, 0.03)),
    "leaf": (1.0, (0.06, 0.11, 0.035)),
    "water": (1.0, (0.02, 0.1, 0.11)),
})  # fmt: skip
for name in b.MATERIALS:
    b.quads.setdefault(name, [])
b.swaps.update(metal="steel", corrugated="steel", concrete="pale", brick="stone", plaster="pale", roof="pale")
b.SIGN_LIGHT = {("wide", 0): (0.3, 0.24, 0.15), ("wide", 1): (0.2, 0.28, 0.3), ("tall", 0): (0.3, 0.22, 0.1)}

BRONZE, CHARCOAL, SOFT = (0.62, 0.42, 0.22), (0.16, 0.16, 0.17), (1.0, 0.74, 0.46)
POOL = (0.08, 0.62, 0.66)


def glow_of(color, power):
    return tuple(c * power for c in color)


def strip(at, along, long, power=14):
    """A thin line of warm light set into an edge."""
    box("light", np.abs(along) * long + (1 - np.abs(along)) * 0.06, at, SOFT, glow=glow_of(SOFT, power))


def tree(at, high=5.0, wide=1.7, cards=520, green=None):
    at = np.array(at, dtype=float)
    green = green or dice.choice([(0.8, 1.0, 0.6), (0.65, 0.9, 0.55), (1.0, 1.0, 0.55)])
    middle = at + UP * (high - wide)
    rod("deck", at, middle, 0.2, (0.6, 0.55, 0.5), 6)
    lathe("leaf", [(0, -0.6 * wide), (0.6 * wide, -0.2 * wide), (0.6 * wide, 0.3 * wide), (0, 0.7 * wide)], middle, 8, tuple(c * 0.35 for c in green))
    for _ in range(cards):
        leaf(middle, wide * dice.uniform(0.7, 1.05), dice.uniform(0.18, 0.34), green)


def leaf(middle, far, size, green, squash=0.85):
    """One small patch of leaves, facing roughly away from the middle of the tree."""
    way = np.array([dice.gauss(0, 1) for _ in range(3)])
    way /= np.linalg.norm(way)
    spot = middle + way * far * (1, squash, 1) + np.array([dice.uniform(-0.12, 0.12) for _ in range(3)])
    face = way + UP * 0.5 + np.array([dice.uniform(-0.5, 0.5) for _ in range(3)])
    face /= np.linalg.norm(face)
    side = np.cross(face, X if abs(face[0]) < 0.8 else Z)
    side /= np.linalg.norm(side)
    turn = dice.uniform(0, 3)
    over = np.cross(face, side)
    p = (side * math.cos(turn) + over * math.sin(turn)) * size / 2
    q = np.cross(face, p)
    shade = dice.uniform(0.55, 1.25)
    quad("leaf", spot - p, spot - q * 0.7, spot + p, spot + q * 0.7, tuple(c * shade for c in green))


def hedge(a, c, high=0.8, thick=0.6, green=(0.55, 0.85, 0.45)):
    """A clipped hedge between two points along X or Z."""
    a, c = np.array(a, dtype=float), np.array(c, dtype=float)
    along = np.abs(c - a) / max(np.linalg.norm(c - a), 1e-6)
    long = np.linalg.norm(c - a)
    size = along * long + (X + Z - along) * thick + UP * high
    box("leaf", size, (a + c) / 2 + UP * high / 2, green, cell=0.7)
    across = X + Z - along
    for _ in range(int(long * 22)):
        spot = (a + c) / 2 + along * dice.uniform(-0.5, 0.5) * long + UP * (high + 0.01)
        if dice.random() < 0.5:
            spot = spot + across * dice.uniform(-0.5, 0.5) * thick
        else:
            spot = spot + across * thick / 2 - UP * dice.uniform(0, high)
        leaf(spot, 0.02, dice.uniform(0.13, 0.22), green)


def planter(a, c, high=0.5, trees=0, tall=2.6):
    a, c = np.array(a, dtype=float), np.array(c, dtype=float)
    along = np.abs(c - a) / np.linalg.norm(c - a)
    long = np.linalg.norm(c - a)
    size = along * (long + 0.3) + (X + Z - along) * 0.8 + UP * high
    box("stone", size, (a + c) / 2 + UP * high / 2, cell=0.9)
    hedge(a + UP * high, c + UP * high, 0.4, 0.55)
    for i in range(trees):
        tree(a + (c - a) * (i + 0.5) / trees + UP * high, tall, tall * 0.34, 170)


def rail(a, c):
    """Slim bronze posts with a handrail and a line of light at the foot."""
    a, c = np.array(a, dtype=float), np.array(c, dtype=float)
    long = np.linalg.norm(c - a)
    count = max(2, round(long / 1.1))
    for i in range(count + 1):
        foot = a + (c - a) * i / count
        rod("steel", foot, foot + UP, 0.05, BRONZE)
    for y in (0.35, 0.68, 1.0):
        rod("steel", a + UP * y, c + UP * y, 0.05 if y == 1 else 0.025, BRONZE)
    strip((a + c) / 2 + UP * 0.06, np.abs(c - a) / long, long, 9)


def pool(at, wide, deep, high=0.35):
    at = np.array(at, dtype=float)
    for size, move in (((wide + 0.7, high, 0.35), (0, 0, 1)), ((0.35, high, deep), (1, 0, 0))):
        for s in (-1, 1):
            shift = np.array(move) * s * np.array([wide / 2 + 0.17, 0, deep / 2 + 0.17])
            box("stone", size, at + shift + UP * high / 2, cell=0.8)
    low, across, back = at + (-wide / 2, high - 0.08, deep / 2), X * wide, Z * -deep
    nx, nz = max(1, round(wide)), max(1, round(deep))
    for i in range(nx):
        for j in range(nz):
            p = low + across * i / nx + back * j / nz
            quad("water", p, p + across / nx, p + across / nx + back / nz, p + back / nz, POOL, glow=glow_of(POOL, 3.2))


def lounger(at, turn=0.0):
    at = np.array(at, dtype=float)
    box("cloth", (0.65, 0.14, 1.9), at + UP * 0.32, (0.95, 0.92, 0.85), turn)
    box("deck", (0.7, 0.2, 1.95), at + UP * 0.14, (0.9, 0.8, 0.7), turn)
    head = np.array([math.sin(turn), 0, math.cos(turn)]) * -0.7
    box("cloth", (0.65, 0.12, 0.6), at + head + UP * 0.48, (0.95, 0.92, 0.85), turn, 0.5)


def parasol(at):
    at = np.array(at, dtype=float)
    rod("steel", at, at + UP * 2.4, 0.06, BRONZE)
    lathe("steel", [(1.35, 2.0), (0, 2.55)], at, 8, (2.3, 2.1, 1.8))
    lathe("steel", [(0.5, 0.0), (0.5, 0.06), (0, 0.06)], at, 10, CHARCOAL)
    lathe("deck", [(0.45, 0.7), (0.45, 0.75), (0, 0.75)], at, 10)


def lobby(low, along, out, wide, shop=False, high=4.5):
    """Floor to ceiling glass between bronze posts, with a stone band and a line of light above."""
    count = round(wide / 2.4)
    bay = wide / count
    for i in range(count):
        at = low + along * (bay * i + 0.06) - out * 0.05
        b.pane(at + UP * 0.2, along, bay - 0.12, high - 1.1, True, SOFT, out, 0.99 if shop else 0.7)
    for i in range(count + 1):
        size = np.abs(along) * 0.12 + np.abs(out) * 0.34 + UP * (high - 0.8)
        box("steel", size, low + along * bay * i + UP * (high - 0.8) / 2, BRONZE, cell=1.5)
    flat = np.abs(along) * (wide + 0.3) + np.abs(out) * 0.5
    box("slate", np.abs(along) * wide + np.abs(out) * 0.2 + UP * 0.22, low + along * wide / 2 + UP * 0.11, cell=1)
    box("stone", flat + UP * 0.85, low + along * wide / 2 + UP * (high - 0.42) - out * 0.02, cell=1)
    strip(low + along * wide / 2 + UP * (high - 0.89) + out * 0.2, along, wide, 26)


def fins(low, along, out, wide, high, count, deep=0.5):
    for i in range(count + 1):
        size = np.abs(along) * 0.22 + np.abs(out) * deep + UP * high
        box("stone", size, low + along * wide * i / count + UP * high / 2 + out * deep * 0.4, cell=1.8)


def slab(at, wide, deep, thick=0.3, top="pale"):
    """A floor plate with a finished top. at is the middle of the top."""
    at = np.array(at, dtype=float)
    box("stone", (wide, thick, deep), at - UP * thick / 2, cell=1.2, faces="xXzZ")
    a = at + (-wide / 2, 0, deep / 2)
    c = at + (wide / 2, 0, -deep / 2)
    sheet(top, a, (c[0], a[1], a[2]), c, (a[0], a[1], c[2]), 0.8)


SUITE = dict(
    mat="slate", trim="stone", bay=2.4, opening=(0.93, 2.35), sill=0.35, depth=0.14, lit=0.62, ledges=False,
    bands=True, boarded=0.0, frame=BRONZE, parts=2, shuttered=0.0, lamps=(4, 0, 0, 8), parapet=False,
)  # fmt: skip


def spire():
    """The tall one at the back, with a garden floor half way up."""
    at = np.array([15.0, 0, 15.0])
    lobby(at + (-6, 0, 7), X, Z, 12)
    lobby(at + (6, 0, 7), -Z, X, 14)
    slab(at + UP * 4.5, 12.6, 14.6)
    suite = look(**SUITE)
    slab(at + UP * 20.75, 12.8, 14.8, 0.45)
    for base, floors in ((4.5, 4), (20.6, 3)):
        tower(at + UP * base, (11.6, 13.6), floors, suite, False)
        high = floors * 3
        fins(at + (-5.8, base, 6.8), X, Z, 11.6, high, 5)
        fins(at + (5.8, base, 6.8), -Z, X, 13.6, high, 6)
        slab(at + UP * (base + high + 0.3), 12.8, 14.8, 0.45, "deck")
    # The garden floor: a glass core set back behind trees.
    core = at + UP * 16.8
    lobby(core + (-3.8, 0, 4.4), X, Z, 7.6, high=3.6)
    lobby(core + (3.8, 0, 4.4), -Z, X, 8.8, high=3.6)
    for x, z in ((-5.6, 6.6), (0, 6.6), (5.6, 6.6), (5.6, 0), (5.6, -6.6)):
        box("stone", (0.45, 3.6, 0.45), core + (x, 1.8, z), cell=1.2)
    planter(core + (-4.6, 0, 6.2), core + (4.4, 0, 6.2), 0.45, 4, 2.7)
    planter(core + (5.2, 0, 5), core + (5.2, 0, -6), 0.45, 4, 2.7)
    strip(core + UP * 3.45 + Z * 6.9, X, 11.6, 22)
    strip(core + UP * 3.45 + X * 5.9, Z, 13.6, 22)
    # The top: a smaller glass storey, a roof garden and lights that draw its edge.
    top = at + UP * 29.9
    lobby(top + (-4.4, 0, 3.2), X, Z, 7.4, high=3.4)
    lobby(top + (3.0, 0, 3.2), -Z, X, 8.4, high=3.4)
    slab(top + (-0.7, 3.6, -1), 8.2, 9.2, 0.3)
    planter(top + (-4.6, 0, 6.6), top + (3.6, 0, 6.6), 0.45, 3, 2.4)
    planter(top + (5.6, 0, 4.4), top + (5.6, 0, -5.5), 0.45, 3, 2.4)
    rail(top + (-6.2, 0, 7.2), top + (6.2, 0, 7.2))
    rail(top + (6.2, 0, 7.2), top + (6.2, 0, -7.2))
    parasol(top + (4.0, 0, 4.9))
    for x in (-3, -1.4, 0.2):
        box("steel", (1.2, 0.7, 5), top + (x, 4.0, -1.2), (0.7, 0.7, 0.7), cell=1.2)
    rod("steel", top + (1.6, 3.6, -3.6), top + (1.6, 6.5, -3.6), 0.12, BRONZE, 6)
    box("light", (0.2, 0.2, 0.2), top + (1.6, 6.5, -3.6), (1, 0.2, 0.15), glow=(8, 1, 0.8))


def terraces():
    """Flats that step back as they rise. Each step is a garden, and the roof has a pool."""
    at = np.array([15.0, 0, 31.0])
    lobby(at + (-7.2, 0, 7.2), X, Z, 14.4, True)
    lobby(at + (7.2, 0, 7.2), -Z, X, 14.4, True)
    suite = look(**(SUITE | dict(mat="pale", bay=2.8, opening=(0.88, 2.3), lit=0.55, bands=False)))
    side, base = 14.4, 4.5
    for step, floors in enumerate((2, 1, 1)):
        middle = at + (-(14.4 - side) / 2, base, -(14.4 - side) / 2)
        slab(middle + UP * 0.02, side + 0.3, side + 0.3, 0.3, "deck")
        inner = side - (0.3 if step == 0 else 3.4)
        home = middle + (-(side - inner) / 2, 0, -(side - inner) / 2)
        if step:
            edge = side / 2 - 0.2
            rail(middle + (-edge, 0, edge), middle + (edge, 0, edge))
            rail(middle + (edge, 0, edge), middle + (edge, 0, -edge))
            planter(middle + (-edge + 0.6, 0, edge - 0.75), middle + (edge - 4.2, 0, edge - 0.75), 0.45, 2, 2.2)
            planter(middle + (edge - 0.75, 0, edge - 4.2), middle + (edge - 0.75, 0, -edge + 0.6), 0.45, 2, 2.2)
            parasol(middle + (edge - 1.7, 0, edge - 1.7))
        tower(home, (inner, inner), floors, suite, False)
        for along, out, corner in ((X, Z, (-inner / 2, 0, inner / 2)), (-Z, X, (inner / 2, 0, inner / 2))):
            for floor in range(1, floors + 1):
                line = home + corner + along * inner / 2 + UP * (3 * floor - 0.16)
                box("stone", np.abs(along) * (inner + 0.7) + np.abs(out) * 0.7 + UP * 0.3, line + out * 0.1, cell=1)
                strip(line - UP * 0.17 + out * 0.3, along, inner, 11)
        side, base = inner, base + floors * 3
    top = at + (-(14.4 - side) / 2, base + 0.1, -(14.4 - side) / 2)
    slab(top, side + 0.5, side + 0.5, 0.3, "deck")
    edge = side / 2
    pool(top + (-0.2, 0, 0.8), 5.0, 2.8)
    rail(top + (-edge, 0, edge), top + (edge, 0, edge))
    rail(top + (edge, 0, edge), top + (edge, 0, -edge))
    planter(top + (-edge + 0.7, 0, -edge + 0.7), top + (edge - 0.7, 0, -edge + 0.7), 0.45, 3, 2.4)
    for x in (-2.2, -1.1, 0.0):
        lounger(top + (x, 0, -1.7))
    parasol(top + (1.7, 0, -1.6))


def clinic():
    """A low stone building with a landing pad on its roof."""
    at = np.array([31.0, 0, 15.0])
    lobby(at + (-7.2, 0, 6.2), X, Z, 14.4)
    lobby(at + (7.2, 0, 6.2), -Z, X, 12.4)
    slab(at + UP * 4.5, 14.8, 12.8)
    rooms = look(**(SUITE | dict(mat="stone", bay=2.33, opening=(0.52, 2.2), sill=0.4, depth=0.4, lit=0.7, parts=1)))
    tower(at + UP * 4.5, (14, 12), 3, rooms, False)
    roof = at + UP * 13.6
    slab(roof, 14.7, 12.7, 0.5)
    for along, size in ((X, (14.7, 0.6, 0.35)), (Z, (0.35, 0.6, 12.7))):
        for s in (-1, 1):
            move = (0, 0.3, s * 6.2) if along is X else (s * 7.2, 0.3, 0)
            box("stone", size, roof + move, cell=1)
    pad = roof + (1.6, 0, 0.4)
    lathe("slate", [(4.6, 0), (4.6, 0.5), (4.3, 0.55), (2.2, 0.55), (0, 0.55)], pad, 28, (1.6, 1.6, 1.6))
    lathe("light", [(3.75, 0.57), (3.6, 0.575)], pad, 28, (0.9, 0.95, 1.0))
    for i in range(12):
        t = math.pi * i / 6
        box("light", (0.2, 0.12, 0.2), pad + (4.45 * math.cos(t), 0.6, 4.45 * math.sin(t)), (0.5, 1, 0.85), glow=(4, 9, 7.5))
    flyer(pad + UP * 0.6, 0.6)
    planter(roof + (-6.3, 0, 5.2), roof + (-6.3, 0, -5.0), 0.45, 3, 2.5)
    for z in (-3.6, -1.2):
        box("steel", (1.6, 1.0, 1.6), roof + (-4.4, 0.5, z), (0.8, 0.8, 0.8), cell=0.9)


def flyer(at, turn):
    """A small private aircraft with four covered rotors."""
    at = np.array(at, dtype=float)
    spin = np.array([[math.cos(turn), 0, math.sin(turn)], [0, 1, 0], [-math.sin(turn), 0, math.cos(turn)]])
    pearl = (3.0, 2.9, 2.75)
    rings = [(-1.9, 0.12), (-1.5, 0.42), (-0.7, 0.72), (0.3, 0.8), (1.2, 0.62), (1.8, 0.25)]
    for (z0, r0), (z1, r1) in zip(rings, rings[1:]):
        for i in range(12):
            s, t = 2 * math.pi * i / 12, 2 * math.pi * (i + 1) / 12
            spots = [(r0, s, z0), (r1, s, z1), (r1, t, z1), (r0, t, z0)]
            points = [at + spin @ np.array([r * math.cos(a), 0.95 + r * 0.8 * math.sin(a), z]) for r, a, z in spots]
            glassy = z0 >= 0.3 and 0.4 < s < 2.7
            quad("steel", *points[::-1], (0.1, 0.12, 0.14) if glassy else pearl)
    for x in (-1, 1):
        for z in (-1.25, 1.2):
            hub = at + spin @ np.array([x * 1.95, 1.25, z])
            lathe("steel", [(0.78, 0), (0.86, 0.12), (0.8, 0.26), (0.7, 0.24), (0.7, 0.05), (0, 0.05)], hub, 16, pearl)
            for part in range(3):
                box("steel", (1.3, 0.02, 0.12), hub + UP * 0.16, (0.15, 0.15, 0.15), part * 1.05, cell=9)
            rod("steel", at + spin @ np.array([x * 0.5, 1.2, z * 0.7]), hub, 0.16, pearl, 6)
        rod("steel", at + spin @ np.array([x * 0.7, 0.1, -1]), at + spin @ np.array([x * 0.7, 0.1, 1]), 0.09, CHARCOAL)
        for z in (-0.6, 0.6):
            rod("steel", at + spin @ np.array([x * 0.7, 0.1, z]), at + spin @ np.array([x * 0.4, 0.6, z]), 0.07, CHARCOAL)


def garden():
    """The private garden inside the gates, where the other block has its market."""
    low, high, y = 23.2, 38.6, 0.17
    middle = np.array([30.9, y, 30.9])
    for x in (low, middle[0] + 1.6):
        for z in (low, middle[2] + 1.6):
            wide = high - middle[0] - 1.8
            a = np.array([x, y + 0.14, z + wide])
            box("stone", (wide + 0.3, 0.14, wide + 0.3), (x + wide / 2, y + 0.05, z + wide / 2), cell=1.2, faces="xXzZ")
            sheet("grass", a, a + X * wide, a + (wide, 0, -wide), a - Z * wide, 0.8, (0.75, 1.15, 0.6))
    lathe("stone", [(3.3, 0), (3.3, 0.5), (2.9, 0.5), (2.9, 0.3)], middle, 32)
    for i in range(32):
        s, t = 2 * math.pi * i / 32, 2 * math.pi * (i + 1) / 32
        for r0, r1 in ((0, 1.4), (1.4, 2.9)):
            points = [middle + (r * math.cos(k), 0.4, r * math.sin(k)) for r, k in ((r0, t), (r1, t), (r1, s), (r0, s))]
            quad("water", *points, POOL, glow=glow_of(POOL, 1.6))
    lathe("stone", [(0.4, 0.3), (0.3, 1.1), (1.1, 1.3), (1.15, 1.42), (0.25, 1.4), (0.2, 2.0), (0.55, 2.12), (0, 2.14)], middle, 20)
    for i in range(10):
        t = 2 * math.pi * i / 10
        box("light", (0.16, 0.08, 0.16), middle + (3.1 * math.cos(t), 0.53, 3.1 * math.sin(t)), SOFT, glow=glow_of(SOFT, 26))
    for x in (low + 1.4, high - 1.3):
        for z in (low + 1.4, high - 1.3):
            tree((x, y, z), dice.uniform(5.4, 6.4), 1.9, 800)
    for x, z in ((low + 1.3, 28.0), (28.0, low + 1.3), (high - 1.2, 28.0), (28.0, high - 1.2)):
        tree((x, y, z), 4.2, 1.35, 420)
    for s in (-1.9, 1.9):
        for a, c in ((low + 0.3, 27.3), (34.5, high - 0.5)):
            hedge((a, y + 0.1, middle[2] + s * 1.25), (c, y + 0.1, middle[2] + s * 1.25), 0.6, 0.5)
            hedge((middle[0] + s * 1.25, y + 0.1, a), (middle[0] + s * 1.25, y + 0.1, c), 0.6, 0.5)
    for x, z, turn in ((26.3, 30.9, 1.57), (30.9, 26.3, 0), (35.6, 32.3, 1.57), (32.3, 35.6, 0)):
        box("deck", (2.0, 0.1, 0.55), (x, y + 0.45, z), turn=turn)
        box("stone", (1.6, 0.4, 0.4), (x, y + 0.2, z), turn=turn)


def gates():
    """A wall, railings, cameras and guards, so that the garden stays private."""
    y, line = 0.17, 39.0
    for along, out in ((X, Z), (Z, X)):
        for start, end in ((23.0, 29.0), (32.8, 39.0)):
            middle = along * (start + end) / 2 + out * line + UP * y
            long = end - start
            box("stone", along * long + out * 0.4 + UP * 0.8, middle + UP * 0.4, cell=0.8)
            strip(middle + UP * 0.84 + out * 0.1, along, long, 7)
            for i in range(round(long / 0.32) + 1):
                foot = along * (start + i * 0.32) + out * line + UP * (y + 0.8)
                rod("steel", foot, foot + UP * 1.6, 0.045, CHARCOAL)
            for high in (1.0, 2.25):
                rod("steel", middle - along * long / 2 + UP * high, middle + along * long / 2 + UP * high, 0.06, CHARCOAL)
            for x in (start, end):
                pier = along * x + out * line + UP * y
                box("stone", (0.75, 2.8, 0.75), pier + UP * 1.4, cell=0.9)
                box("stone", (0.95, 0.16, 0.95), pier + UP * 2.88)
                box("light", (0.4, 0.4, 0.4), pier + UP * 3.15, SOFT, glow=glow_of(SOFT, 24))
        for x in (29.9, 31.9):
            b.person(along * x + out * (line + 0.2) + UP * y)
    for spot in ((39.0, 39.0), (39.0, 23.0), (23.0, 39.0)):
        top = np.array([spot[0], y + 3.3, spot[1]])
        rod("steel", top, top + UP * 1.3, 0.08, CHARCOAL)
        box("steel", (0.25, 0.22, 0.55), top + (0.1, 1.35, 0.2), (0.9, 0.9, 0.9), 0.8, 0.3)
        box("light", (0.08, 0.08, 0.08), top + (0.3, 1.35, 0.4), (1, 0.15, 0.1), glow=(6, 0.6, 0.4))


def lamp(at, out):
    at, out = np.array(at, dtype=float), np.array(out)
    rod("steel", at, at + UP * 5.2, 0.13, CHARCOAL, 8)
    arm = at + UP * 5.2 + out * 0.8
    box("steel", np.abs(out) * 1.8 + np.abs(np.cross(out, UP)) * 0.22 + UP * 0.1, arm, CHARCOAL)
    box("light", np.abs(out) * 1.4 + np.abs(np.cross(out, UP)) * 0.14 + UP * 0.05, arm - UP * 0.07, SOFT, glow=glow_of(SOFT, 26))


def ads():
    """The block's own ads. They use the image layout of the city look sample."""
    where = b.FOLDER.parent / "city_look" / "build.py"
    spec = importlib.util.spec_from_file_location("city_ads", where)
    city = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(city)
    ink, gold, white, mist = (0.006, 0.006, 0.008), (0.75, 0.42, 0.14), (0.9, 0.87, 0.8), (0.42, 0.62, 0.64)
    city.TALL = [
        (ink, ink, [("QUIET", 2.6, 0.5, gold), ("IS", 1.5, 0.3, white), ("EARNED", 0.6, 0.45, gold), ("AURELIAN", -2.4, 0.2, white)])
    ] * 4
    city.WIDE = [
        (ink, [("YOUNGER", 0.3, 0.5, gold), ("BY APPOINTMENT", -0.45, 0.24, white)]),
        (mist, [("CLEAN AIR", 0.3, 0.5, ink), ("INCLUDED", -0.45, 0.28, ink)]),
    ] * 2
    city.FOLDER = b.FOLDER / "textures"
    city.ads()
    (city.FOLDER / "ads.png").rename(city.FOLDER / "uptown_ads.png")


def build():
    dice.seed(11)
    b.streets("flagstone")
    spire()
    terraces()
    clinic()
    garden()
    gates()
    b.sign(dict(at=(21.35, 23.0, 15), size=(3.0, 12.0, 1), side=False, wide=False, which=0, scroll=0.05))
    b.sign(dict(at=(31, 11.6, 21.5), size=(5.6, 2.8, 1), side=True, wide=True, which=0, scroll=0))
    b.sign(dict(at=(22.6, 8.4, 31), size=(5.6, 2.8, 1), side=False, wide=True, which=1, scroll=0))
    for spot, out in (((39.0, 0.17, 20.5), X), ((39.0, 0.17, 10), X), ((9.5, 0.17, 39.0), Z), ((20.5, 0.17, 39.0), Z)):
        lamp(spot, out)
    black, pearl, wine = (0.09, 0.09, 0.1), (2.2, 2.1, 1.95), (0.5, 0.07, 0.08)
    for spot, along_x, way, tint, van in (
        ((13, 0, 41.5), True, 1, black, False), ((18.6, 0, 41.5), True, 1, pearl, False),
        ((31.5, 0, 44.4), True, 1, black, False), ((22, 0, 49.6), True, -1, black, False),
        ((41.5, 0, 14.5), False, 1, wine, False), ((44.4, 0, 31.5), False, 1, black, False),
        ((49.4, 0, 16), False, -1, pearl, False),
    ):  # fmt: skip
        b.car(np.array(spot, dtype=float), along_x, way, tint, van)
    shades = [(0.07, 0.07, 0.08), (0.75, 0.72, 0.66), None]
    for _ in range(9):
        side = dice.uniform(38.6, 39.3)
        far = dice.uniform(8, 21)
        spot = (far, 0.17, side) if dice.random() < 0.5 else (side, 0.17, far)
        b.person(np.array(spot), dice.choice(shades))
    for spot in ((28.6, 0.2, 33.4), (33.6, 0.2, 29.2), (34.4, 0.2, 30.9), (30.9, 0.2, 35)):
        b.person(np.array(spot), dice.choice(shades))
    for x, z in ((8, 40.0), (12, 40.0), (16, 40.0), (40.0, 8), (40.0, 12), (40.0, 17)):
        box("steel", (0.18, 0.9, 0.18), (x - 0.75 * (x == 40), 0.6, z - 0.75 * (z == 40)), CHARCOAL)


if __name__ == "__main__":
    build()
    print(sum(len(q) for q in b.quads.values()) * 2, "triangles to light")
    if "ads" in sys.argv:
        ads()
    samples = [int(a) for a in sys.argv[1:] if a.isdigit()]
    b.write(*b.bake(samples[0] if samples else 96), "uptown")
