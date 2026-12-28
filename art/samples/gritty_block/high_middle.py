"""Builds the high-middle block: brick lofts, slim flats and offices around a square with cafés.

Run: python art/samples/gritty_block/high_middle.py [light samples per point]
"""

import numpy as np
import parts as p
import high as u
from block import UP, X, Z, box, dice, drape, lathe, look, person, rod, sheet, streets, tank, tower

DARK, CREAM = (0.13, 0.14, 0.15), (0.95, 0.9, 0.8)


def lofts():
    at = p.LEFT
    p.ground_floor(at, 14.4, 14.4, u.lobby, shop=True)
    style = look(
        mat="brick", tint=(1.5, 1.35, 1.25), trim="stone", bay=3.5, opening=(0.8, 2.15), sill=0.5, depth=0.32, lit=0.6,
        ledges=False, bands=True, boarded=0, shuttered=0, frame=DARK, parts=4, lamps=(5, 0, 1, 6),
    )  # fmt: skip
    tower(at + UP * 4.5, (14, 14), 6, style, False)
    for along, out, start in ((X, Z, (-7, 0, 7)), (-Z, X, (7, 0, 7))):
        for i in range(5):
            size = np.abs(along) * 0.5 + np.abs(out) * 0.3 + UP * 18
            box("brick", size, at + start + along * 3.5 * i + UP * 13.5 + out * 0.1, (1.4, 1.25, 1.15), cell=2)
        for x in (1.75, 8.75):
            corner = at + start + along * x + UP * 3.35 + out * 0.15
            color = dice.choice([(0.12, 0.3, 0.24), (0.55, 0.16, 0.1), (0.14, 0.2, 0.36)])
            a = corner - along * 1.6
            drape(a, along * 3.4, out * 1.4 - UP * 0.5, color, 0.03)
    roof = at + UP * 22.5
    sheet("deck", roof + (-3, 0.06, 6.4), roof + (6.4, 0.06, 6.4), roof + (6.4, 0.06, -3), roof + (-3, 0.06, -3), 0.8)
    u.planter(roof + (-2.6, 0.06, 5.9), roof + (3.5, 0.06, 5.9), 0.45, 3, 2.6)
    u.planter(roof + (5.9, 0.06, 3.0), roof + (5.9, 0.06, -2.4), 0.45, 3, 2.6)
    for x, z in ((0, 3), (3.2, 2.5), (2.2, -0.8)):
        p.table(roof + (x, 0.06, z), CREAM)
    for i in range(4):
        p.string_lights(roof + (-3, 3.0, 6.2 - i * 3), roof + (6.2, 2.8, 6.2 - i * 3), 0.5, count=10)
    for x in (-3, 6.2):
        for z in (6.2, -2.8):
            rod("metal", roof + (x, 0, z), roof + (x, 3.0, z), 0.08, DARK)
    tank(roof + (-4.6, 3.2, -4.2))
    box("brick", (3, 2.6, 3), roof + (0.6, 1.3, -5), (1.4, 1.3, 1.2), cell=1)
    box("metal", (1, 2, 0.1), roof + (0.6, 1.0, -3.45), (0.3, 0.4, 0.4))


def flats():
    at = p.BACK
    p.ground_floor(at, 12.6, 13.6, u.lobby)
    style = look(**(u.SUITE | dict(mat="pale", bay=3.0, opening=(0.9, 2.3), lit=0.6, bands=False, frame=DARK, lamps=(5, 1, 1, 5))))
    tower(at + UP * 4.5, (12, 12), 8, style, False)
    for along, out in ((X, Z), (-Z, X)):
        for floor in range(8):
            line = at + out * 6 + UP * (4.5 + 3 * floor)
            box("pale", np.abs(along) * 12.3 + np.abs(out) * 0.3 + UP * 0.3, line, cell=1.2)
            side = -1 if floor % 2 else 1
            p.balcony(line + along * side * 3 + UP * 0.1, along, out, 5.6, 1.5, DARK, 0.7)
    roof = at + UP * 28.5
    u.slab(roof + UP * 0.05, 12.6, 12.6, 0.4)
    for a, c in (((-5.8, 0.1, 5.8), (5.8, 0.1, 5.8)), ((5.8, 0.1, 5.8), (5.8, 0.1, -5.8))):
        u.rail(roof + a, roof + c)
    sheet("grass", roof + (-5.2, 0.12, 5.2), roof + (1.5, 0.12, 5.2), roof + (1.5, 0.12, 0.5), roof + (-5.2, 0.12, 0.5), 0.8, (0.8, 1.1, 0.6))
    u.tree(roof + (-3.4, 0.1, 3.4), 3.2, 1.1, 300)
    p.solar(roof + (0, 0.1, -3), 9, 4.6)
    p.table(roof + (3.6, 0.1, 3.4), CREAM)


def offices():
    at = p.RIGHT
    p.ground_floor(at, 14.4, 12.4, u.lobby, shop=True)
    style = look(
        mat="stone", tint=(0.85, 0.85, 0.85), trim="steel", bay=2.33, opening=(0.72, 2.0), sill=0.6, depth=0.3, lit=0.65,
        ledges=False, bands=False, boarded=0, shuttered=0, frame=DARK, parts=2, lamps=(3, 2, 1, 5),
    )  # fmt: skip
    tower(at + UP * 4.5, (14, 12), 4, style, False)
    for along, out, start, wide in ((X, Z, (-7, 0, 6), 14), (-Z, X, (7, 0, 6), 12)):
        u.fins(at + start + UP * 4.5, along, out, wide, 12, 6, 0.4)
    roof = at + UP * 16.5
    sheet("grass", roof + (-6.4, 0.06, 5.4), roof + (6.4, 0.06, 5.4), roof + (6.4, 0.06, -5.4), roof + (-6.4, 0.06, -5.4), 0.8, (0.85, 1.05, 0.6))
    p.solar(roof + (-2.6, 0.08, 1.2), 6.5, 6.2)
    for x, z in ((3.5, 3.2), (3.5, 0), (3.5, -3.2)):
        box("pale", (2.4, 0.5, 2.0), roof + (x, 0.3, z), cell=1)
        box("light", (2.0, 0.06, 1.6), roof + (x, 0.58, z), (0.9, 0.8, 0.6), glow=(2.2, 1.8, 1.2))
    box("steel", (3, 1.2, 1.8), roof + (-2, 0.7, -4), (0.7, 0.7, 0.7), cell=0.8)


def square():
    y = p.GROUND
    for x, z in ((25, 25.5), (25, 36.5), (36.5, 25), (36.6, 36.6), (30.8, 30.8)):
        lathe("stone", [(1.15, 0), (1.15, 0.5), (0.95, 0.5), (0.95, 0.42), (0, 0.42)], (x, y, z), 20)
        u.tree((x, y + 0.4, z), dice.uniform(5, 6.2), 1.7, 620)
    for x, z in ((27.8, 26), (30.4, 25.2), (33.2, 26.4), (26, 29.4), (25.2, 32.6), (27.8, 34.4), (33.8, 30), (34.6, 33.2), (30.4, 35.6)):
        p.table((x, y, z), dice.choice([CREAM, (0.6, 0.16, 0.1), (0.12, 0.3, 0.26), CREAM]))
        for _ in range(dice.randint(0, 2)):
            person(np.array([x + dice.uniform(-1.3, 1.3), y, z + dice.uniform(-1.3, 1.3)]))
    p.cart((29.4, y, 38.2), (0.25, 0.42, 0.4))
    posts = [(23.4, 23.4), (38.4, 23.4), (23.4, 38.4), (38.4, 38.4)]
    for x, z in posts:
        rod("metal", (x, y, z), (x, 5.4, z), 0.12, DARK, 8)
    for i in range(6):
        k = 23.4 + i * 3
        p.string_lights((k, 5.3, 23.4), (23.4 + 15 - (k - 23.4) * 0.2, 5.3, 38.4 - i * 1.4), 1.0, count=14)
    for x in (31.5, 32.1, 32.7, 33.3):
        for s in (-0.45, 0.45):
            hub = np.array([x, y + 0.34, 37.6 + s])
            rod("metal", hub - X * 0.03, hub + X * 0.03, 0.62, (0.07, 0.07, 0.07), 12)
        rod("metal", (x, y + 0.4, 37.2), (x, y + 0.85, 37.9), 0.05, (0.6, 0.2, 0.15))


def build():
    streets("flagstone")
    lofts()
    flats()
    offices()
    square()
    p.tall_ad((20.2, 14.5, 38.75), 2.6, 11, 0, True, 0.05)
    p.wide_ad((26.2, 10.8, 21.5), 5.6, 0, True)
    p.wide_ad((22.5, 9.5, 27.8), 5.6, 3, False)
    p.neon("VANTREL", (38.5, 10.8, 20.4), True, (0.55, 0.8, 1.0), 1.15)
    for spot, out in (((39, 0.17, 27), X), ((39, 0.17, 10), X), ((9.5, 0.17, 39), Z), ((22, 0.17, 39), Z)):
        u.lamp(spot, out)
    for x, z in ((12.8, 39.3), (17.6, 39.3), (39.3, 13.5), (39.3, 18.3)):
        u.tree((x, 0.17, z), 4.4, 1.15, 330)
    p.traffic([
        (12, 41.5, "+x", (0.75, 0.76, 0.78)), (18, 41.5, "+x", (0.1, 0.2, 0.34)), (30, 44.3, "+x", (1.6, 1.55, 1.45)),
        (21, 49.6, "-x", (0.45, 0.1, 0.08)), (41.5, 14, "+z", (0.12, 0.26, 0.2)), (41.5, 20.4, "+z", (0.6, 0.6, 0.62)),
        (44.3, 32, "+z", (0.14, 0.14, 0.16)), (49.4, 16, "-z", (1.3, 1.2, 1.0), "van"),
    ])  # fmt: skip
    p.crowd(20)


if __name__ == "__main__":
    p.run("high_middle", build, dict(metal="steel", corrugated="steel", concrete="pale", plaster="pale", roof="pale"), 21)
