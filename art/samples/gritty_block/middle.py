"""Builds the middle block: plain flats and offices, a supermarket with parking on its roof, a bus stop.

Run: python art/samples/gritty_block/middle.py [light samples per point]
"""

import numpy as np
import parts as p
import high as u
from block import UP, X, Z, box, car, cooler, dice, lamp, look, pane, person, rod, roof_clutter, sheet, shops, streets, tower

GREY = (0.42, 0.42, 0.42)


def flats():
    at = p.LEFT
    p.ground_floor(at, 14.4, 14.4, shops)
    style = look(
        mat="plaster", tint=(0.95, 0.78, 0.55), trim="plaster", bay=2.8, opening=(0.55, 1.6), sill=0.85, depth=0.22, lit=0.55,
        ledges=False, bands=True, boarded=0, shuttered=0.05, frame=(0.75, 0.74, 0.7), parts=2, lamps=(6, 1, 2, 4),
    )  # fmt: skip
    tower(at + UP * 4.5, (14, 14), 6, style, False)
    p.balconies(at + UP * 10.5, 14, 4, (0.3, 0.7), color=(0.5, 0.5, 0.48), plants=0.35)
    for along, out in ((X, Z), (-Z, X)):
        for floor in range(6):
            if dice.random() < 0.6:
                cooler(at + out * 7 + along * dice.choice([-6.1, 0, 6.1]) + UP * (4.5 + 3 * floor + 1.0), along, out)
    roof_clutter(at + UP * 22.5, 14, 14, 11)


def offices():
    at = p.BACK
    p.ground_floor(at, 12.6, 14.4, u.lobby)
    style = look(
        mat="concrete", tint=(1.25, 1.25, 1.22), bay=3.0, opening=(0.94, 1.7), sill=0.8, depth=0.25, lit=0.6, ledges=False,
        bands=True, boarded=0, shuttered=0.04, frame=(0.35, 0.35, 0.36), parts=3, lamps=(1, 5, 5, 1),
    )  # fmt: skip
    tower(at + UP * 4.5, (12, 14), 8, style, False)
    for along, out, start, wide in ((X, Z, (-6, 0, 7), 12), (-Z, X, (6, 0, 7), 14)):
        count = round(wide / 3)
        for i in range(count + 1):
            box("concrete", np.abs(along) * 0.35 + np.abs(out) * 0.4 + UP * 24, at + start + along * wide * i / count + UP * 16.5, (1.2, 1.2, 1.18), cell=2.2)
    roof_clutter(at + UP * 28.5, 12, 14, 9)


def supermarket():
    """A wide, low shop with a parking deck on top and a car lift at the corner."""
    at = p.RIGHT
    red = (0.75, 0.16, 0.07)
    for along, out, start, wide in ((X, Z, (-7, 0, 6), 14), (-Z, X, (7, 0, 6), 12)):
        count = round(wide / 2)
        for i in range(count):
            a = at + start + along * (wide / count * i + 0.05)
            pane(a + UP * 0.3, along, wide / count - 0.1, 3.4, True, (0.95, 1.0, 0.9), out, 0.99)
        for i in range(count + 1):
            box("metal", np.abs(along) * 0.12 + np.abs(out) * 0.2 + UP * 3.8, at + start + along * wide / count * i + UP * 1.9, GREY, cell=2)
        middle = at + start + along * wide / 2
        box("metal", np.abs(along) * (wide + 0.5) + np.abs(out) * 0.7 + UP * 1.5, middle + UP * 4.6, red, cell=1.2)
        box("concrete", np.abs(along) * wide + np.abs(out) * 0.2 + UP * 0.3, middle + UP * 0.15, cell=1)
        box("light", np.abs(along) * wide + np.abs(out) * 0.08 + UP * 0.08, middle + out * 0.36 + UP * 3.8, (1, 1, 0.9), glow=(14, 14, 12))
        for level in (0, 1):
            base = middle + UP * (5.4 + level * 3.2)
            box("concrete", np.abs(along) * (wide + 0.4) + np.abs(out) * 0.3 + UP * 1.1, base + UP * 0.5, (1.15, 1.15, 1.1), cell=1)
            if not level:
                for i in range(5):
                    box("concrete", (0.5, 3.2, 0.5), at + start + along * wide * i / 4 + UP * 7 - out * 0.3, cell=1.2)
    for y in (5.35, 8.6):
        sheet("roof", at + (-7, y, 6), at + (7, y, 6), at + (7, y, -6), at + (-7, y, -6), 0.9, (1.4, 1.4, 1.4))
    for x in (-4, 1, 5.5):
        box("light", (1.6, 0.06, 0.12), at + (x, 8.2, 3), (0.9, 1, 0.9), glow=(16, 18, 15))
    tints = [(0.55, 0.55, 0.56), (0.35, 0.1, 0.08), (0.15, 0.22, 0.35), (1.0, 0.98, 0.92), (0.2, 0.2, 0.21), (0.4, 0.42, 0.3)]
    for i, x in enumerate((-5.4, -2.9, -0.4, 2.1, 4.6)):
        box("light", (0.1, 0.02, 4.2), at + (x + 1.25, 8.63, 3.2), (0.7, 0.7, 0.65))
        if i != 3:
            car(at + (x, 8.62, 3.2), False, 1, tints[i % 6], i == 4)
        if i not in (1, 2):
            car(at + (x, 8.62, -3.2), False, -1, tints[(i + 2) % 6])
    box("concrete", (3.2, 4.2, 3.0), at + (-5.2, 10.6, -4.2), (1.2, 1.2, 1.15), cell=1)
    for x, z in ((-6.5, 5.6), (6.5, 5.6), (6.5, -5.6)):
        rod("metal", at + (x, 8.6, z), at + (x, 12.6, z), 0.1, GREY)
        box("light", (0.8, 0.08, 0.3), at + (x * 0.94, 12.6, z), (0.9, 1, 1), glow=(26, 30, 30))


def yard():
    """Parking, a few trees and a bus stop."""
    y = p.GROUND + 0.02
    sheet("paving", (23.5, y, 38), (38, y, 38), (38, y, 23.5), (23.5, y, 23.5), 0.8, (0.5, 0.5, 0.52))
    for i in range(6):
        box("light", (0.1, 0.02, 4.6), (24.4 + 2.6 * i, y + 0.01, 26.2), (0.7, 0.7, 0.64))
    tints = [(0.5, 0.5, 0.52), (0.14, 0.2, 0.32), (0.42, 0.12, 0.1), (0.95, 0.93, 0.88)]
    for i in (0, 1, 3, 4):
        car(np.array([25.7 + 2.6 * i, y, 26.2]), False, 1 if i % 2 else -1, tints[i % 4])
    car(np.array([31, y, 31.4]), True, 1, (0.3, 0.33, 0.3), True)
    for x in (24.4, 28.2, 32):
        u.tree((x, y, 36.4), 4.8, 1.4, 420)
    u.hedge((23.6, y, 37.6), (33.6, y, 37.6), 0.7, 0.6)
    u.hedge((37.6, y, 23.8), (37.6, y, 33.4), 0.7, 0.6)
    # Bus shelter on the corner.
    for x in (34.6, 38.2):
        for z in (36.2, 37.6):
            rod("metal", (x, y, z), (x, y + 2.5, z), 0.09, GREY)
    box("metal", (4.2, 0.12, 2.0), (36.4, y + 2.55, 36.9), GREY)
    box("light", (3.4, 0.05, 0.2), (36.4, y + 2.44, 37), (1, 1, 0.95), glow=(22, 22, 20))
    box("metal", (2.6, 0.1, 0.5), (36.2, y + 0.5, 36.5), (0.5, 0.35, 0.25))
    for x in (35.2, 36, 36.8, 37.5):
        person(np.array([x, y, 37.2 + dice.uniform(-0.2, 0.3)]))
    box("concrete", (0.9, 1.9, 0.8), (33.6, y + 0.95, 35.4), (0.4, 0.5, 0.9), cell=0.6)
    box("light", (0.7, 1.2, 0.05), (33.6, y + 1.15, 35.83), (0.5, 0.8, 1.0), glow=(3, 6, 8))


def bus(at):
    """A city bus on the front street, facing +x."""
    at = np.array(at, dtype=float)
    body = (0.75, 0.78, 0.74)
    box("metal", (10.5, 2.5, 2.4), at + UP * 1.65, body, cell=1)
    box("metal", (10.55, 0.35, 2.45), at + UP * 0.75, (0.1, 0.32, 0.4), cell=2)
    pane(at + (-5.0, 1.55, 1.22), X, 9.8, 1.05, True, (0.9, 1.0, 0.9), Z, 0.7)
    box("light", (0.05, 0.9, 2.0), at + (5.27, 2.1, 0), (0.1, 0.12, 0.14))
    box("light", (0.05, 0.25, 1.4), at + (5.28, 2.72, 0), (1, 0.6, 0.1), glow=(9, 5, 1))
    for z in (-0.9, 0.9):
        box("light", (0.05, 0.16, 0.36), at + (5.28, 0.8, z), (1, 0.95, 0.8), glow=(26, 24, 19))
        for x in (-3.4, 3.2):
            hub = at + (x, 0.48, z * 1.22)
            rod("metal", hub - Z * 0.12, hub + Z * 0.12, 0.95, (0.05, 0.05, 0.05), 14)
    box("metal", (3.5, 0.3, 1.6), at + (-1, 3.02, 0), (0.6, 0.6, 0.6), cell=1)


def build():
    streets()
    flats()
    offices()
    supermarket()
    yard()
    p.tall_ad((21.35, 18, 13.6), 2.8, 14, 2, False, 0.3)
    p.tall_ad((15, 14.5, 38.5), 2.6, 12, 0, True, 0.1)
    p.wide_ad((22.4, 8.6, 31), 7.5, 0, False)
    p.billboard((15.5, 32.6, 15), 8, 3, False, 2.0)
    p.neon("GRISTWELL", (31, 4.65, 21.4), True, (1.0, 0.8, 0.5), 1.0, False, False)
    p.neon("AUTOPLAY", (22.9, 17, 36.8), True, (1.0, 0.65, 0.05), 1.15)
    for spot, out in (((39, 0.17, 27), X), ((39, 0.17, 10), X), ((9.5, 0.17, 39), Z), ((25.5, 0.17, 39), Z)):
        lamp(np.array(spot), np.array(out))
    bus((31.5, 0, 41.9))
    p.traffic([
        (11, 41.6, "+x", (0.5, 0.42, 0.3)), (17, 41.6, "+x", (0.2, 0.24, 0.3)), (21, 49.6, "-x", (0.6, 0.6, 0.62)),
        (41.6, 14, "+z", (0.36, 0.1, 0.08)), (44.3, 28, "+z", (0.8, 0.78, 0.7), "van"), (49.4, 14, "-z", (0.2, 0.3, 0.26)),
        (6, 49.6, "-x", (0.3, 0.3, 0.32)),
    ])  # fmt: skip
    p.crowd(24)


if __name__ == "__main__":
    p.run("middle", build, dict(metal="steel", plaster="pale", concrete="smooth"), 31)
