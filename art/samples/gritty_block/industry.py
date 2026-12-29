"""Builds the main building of a power or factory district. The other industries use a company's
building. See game/city/main_building.gd.

Run: python art/samples/gritty_block/industry.py factory [light samples per point]
Writes factory.bin and factory.json, which holds its glows.
"""

import math
import sys

import block as b
import lot
import numpy as np
from block import UP, X, Z, box, car, lathe, pane, quad, rod, sheet
from lot import block_of, edges, faces, glow_of, halo, line, ring, v

GOLD, ORANGE, RED = (1.0, 0.72, 0.22), (1.0, 0.36, 0.05), (1.0, 0.05, 0.03)


def windows(at, wide, deep, high, rows, color, lit=0.8, bay=1.5):
    """Tall industrial windows on the two sides the camera sees."""
    for corner, along, out, long in faces(wide, deep, at):
        count = round(long / bay)
        step = long / count
        for row in range(rows):
            for i in range(count):
                spot = corner + along * (step * i + 0.14) + UP * (0.7 + row * high) + out * 0.03
                pane(spot, along, step - 0.28, high - 0.7, b.dice.random() < lit, color, out, 0.8)


def disc(at, radius, color, power, count=24):
    """A flat round light that faces up."""
    at = v(*at)
    spots = [at + radius * v(math.cos(t), 0, math.sin(t)) for t in (2 * math.pi * i / count for i in range(count + 1))]
    for a, c in zip(spots, spots[1:]):
        quad("light", c, a, at, at, color, glow=glow_of(color, power))


def cooling_tower(at, foot, high):
    """A concrete tower that is narrowest near the top, with a glow inside its mouth."""
    pale = (1.15, 1.1, 1.0)
    shape = [(foot * (0.62 + 0.38 * ((0.72 - t) / 0.72) ** 2 if t < 0.72 else 0.62 + 0.25 * (t - 0.72)), high * t) for t in (i / 12 for i in range(13))]
    lathe("smooth", shape, at + UP * 0.9, 36, pale)
    top, rim = at + UP * (0.9 + high), shape[-1][0]
    lathe("smooth", [(rim, 0), (rim - 0.25, 0.05), (rim - 0.4, -1.6)], top, 36, pale)
    disc(top - UP * 1.2, rim - 0.42, GOLD, 7)
    ring(top + UP * 0.1, rim + 0.04, GOLD, count=36, power=16, width=0.2)
    ring(at + UP * (0.9 + high * 0.72), foot * 0.63, GOLD, count=36, power=9, width=0.12)
    for i in range(20):
        t = 2 * math.pi * i / 20
        side = v(math.cos(t), 0, math.sin(t))
        rod("smooth", at + side * foot * 1.04, at + side * foot + UP * 1.0, 0.16, pale, 5)
    disc(at + UP * 0.25, foot * 0.9, GOLD, 5)
    halo(top, 14, 9, GOLD, 0.1)
    for i in range(3):
        t = 2 * math.pi * (i / 3 + 0.12)
        box("light", (0.24, 0.24, 0.24), top + v(math.cos(t), 0.02, math.sin(t)) * rim + UP * 0.3, RED, glow=glow_of(RED, 16))


def power_plant():
    """Two cooling towers behind a turbine hall, with a switchyard at the front."""
    cooling_tower(v(-4.7, 0, -4.6), 4.7, 19)
    cooling_tower(v(4.9, 0, -5.2), 4.2, 15.5)
    hall = v(-2.6, 0, 4.7)
    block_of("slate", 13.0, 7.2, 5.4, hall, (1.3, 1.25, 1.15))
    windows(hall, 13.0, 5.4, 3.3, 2, (1.0, 0.8, 0.45))
    sheet("roof", hall + (-6.5, 7.22, 2.7), hall + (6.5, 7.22, 2.7), hall + (6.5, 7.22, -2.7), hall + (-6.5, 7.22, -2.7), 1)
    edges(13.1, 5.5, hall + UP * 7.1, GOLD, 15)
    for i in range(4):
        at = hall + v(-4.8 + i * 3.1, 7.2, 0)
        lathe("steel", [(0.95, 0), (0.95, 1.0), (0.7, 1.4), (0, 1.4)], at, 16, (0.8, 0.8, 0.8))
        ring(at + UP * 1.0, 0.97, GOLD, count=16, power=8, width=0.08)
    for x in (-1.2, 1.6):
        rod("steel", v(x, 6.2, -4), v(x, 6.2, 2.2), 0.8, (0.9, 0.5, 0.25), 12)
    # Transformers behind a fence, with glowing insulators.
    for z in (0.8, 3.8, 6.8):
        at = v(7.2, 0, z)
        block_of("steel", 2.6, 2.3, 1.9, at, (0.55, 0.6, 0.6))
        for i in range(6):
            box("steel", (0.12, 1.8, 2.1), at + v(-1.1 + i * 0.44, 1.2, 0), (0.4, 0.44, 0.44))
        for x in (-0.8, 0, 0.8):
            lathe("smooth", [(0.2, 0), (0.12, 0.3), (0.2, 0.5), (0.12, 0.8), (0.2, 1.0), (0, 1.2)], at + v(x, 2.3, 0), 8, (1.3, 0.9, 0.7))
            box("light", (0.24, 0.24, 0.24), at + v(x, 3.6, 0), GOLD, glow=glow_of(GOLD, 20))
        halo(at + UP * 3.6, 6, 5, GOLD, 0.05)
    for a, c in ((v(5.2, 0, 9.4), v(9.4, 0, 9.4)), (v(9.4, 0, 9.4), v(9.4, 0, -0.8))):
        count = int(np.linalg.norm(c - a) / 1.4)
        for i in range(count + 1):
            at = a + (c - a) * i / count
            rod("metal", at, at + UP * 2.1, 0.09)
        for y in (0.7, 1.4, 2.1):
            rod("metal", a + UP * y, c + UP * y, 0.05)
    car(v(-6.5, 0, 9.0), True, 1, (0.7, 0.7, 0.66))
    lot.passers(4)


def chimney(at, high, radius):
    lathe("brick", [(radius * 1.25, 0), (radius * 1.2, 1.4), (radius, 1.6), (radius * 0.78, high), (radius * 0.92, high), (radius * 0.92, high + 0.6), (radius * 0.6, high + 0.6), (radius * 0.55, high - 1)], at, 20, (1.1, 0.8, 0.65))
    for share in (0.55, 0.78, 1.0):
        ring(at + UP * high * share, radius * (1.03 - 0.22 * share), ORANGE, count=20, power=15, width=0.2)
    box("light", (0.26, 0.26, 0.26), at + UP * (high + 0.9), RED, glow=glow_of(RED, 18))
    halo(at + UP * high, 8, 8, ORANGE, 0.08)


def factory():
    """A brick hall with a sawtooth roof, three chimneys, a furnace and a loading dock."""
    for x, high in ((-6.6, 21), (-2.2, 24.5), (2.2, 18.5)):
        chimney(v(x, 0, -8.0), high, 1.35)
    hall, wide, deep, high = v(-1.6, 0, -0.6), 15.4, 11.4, 7.4
    block_of("brick", wide, high, deep, hall, (0.95, 0.7, 0.6))
    windows(hall, wide, deep, 3.4, 2, (1.0, 0.6, 0.28), 0.85)
    teeth = 5
    step = wide / teeth
    for i in range(teeth):
        x = -wide / 2 + step * i
        a, c = hall + v(x, high, deep / 2), hall + v(x, high, -deep / 2)
        ridge = v(step, 2.3, 0)
        # The glazed side of each tooth faces the camera, as the roof slopes up towards it.
        sheet("corrugated", a, a + ridge, c + ridge, c, 0.8, (0.7, 0.62, 0.55))
        foot, back = a + v(step, 0, 0), c + v(step, 0, 0)
        quad("brick", a, foot, a + ridge, a + ridge, (0.95, 0.7, 0.6))
        panes = 6
        for k in range(panes):
            spot = foot + (back - foot) * (k + 0.06) / panes + v(0.04, 0.2, 0)
            pane(spot, -Z, deep / panes * 0.88, 1.9, b.dice.random() < 0.9, (1.0, 0.55, 0.22), X, 0.8)
        line(a + ridge + v(0.05, 0.05, 0), c + ridge + v(0.05, 0.05, 0), ORANGE, 9, 0.1)
    # The furnace, open at the front.
    core = v(8.0, 0, -6.4)
    lathe("metal", [(2.1, 0), (2.1, 6), (1.3, 9), (1.3, 11.5), (0, 11.5)], core, 20, (0.8, 0.6, 0.5))
    for y in (1.8, 3.6, 5.4):
        ring(core + UP * y, 2.14, ORANGE, count=24, power=18, width=0.26)
    halo(core + UP * 4, 15, 14, ORANGE, 0.12)
    rod("metal", core + UP * 10.6, hall + v(4, 11.4, -4), 0.8, (0.8, 0.6, 0.5), 12)
    # The loading dock along the front, with containers and trucks.
    for i in range(4):
        x = -7.4 + i * 3.7
        box("light", (2.6, 2.4, 0.08), (x + 0.4, 1.7, 5.18), (1.0, 0.75, 0.45), glow=glow_of((1.0, 0.7, 0.35), 5))
        box("steel", (3.1, 0.2, 1.5), (x + 0.4, 3.3, 5.8), (0.9, 0.4, 0.1))
    for i in range(3):
        x = -6.8 + i * 4.6
        box("corrugated", (2.0, 2.1, 4.4), (x, 1.55, 8.0), ((0.95, 0.42, 0.1), (0.3, 0.42, 0.5), (0.95, 0.42, 0.1))[i])
        box("steel", (1.9, 0.4, 4.6), (x, 0.4, 8.0), (0.15, 0.15, 0.15))
    for level, z, tint in ((0, 0.4, (0.3, 0.42, 0.5)), (0, 3.4, (0.9, 0.4, 0.1)), (0, 6.4, (0.5, 0.16, 0.1)), (1, 0.8, (0.9, 0.4, 0.1)), (1, 3.7, (0.45, 0.45, 0.4)), (2, 1.6, (0.3, 0.42, 0.5))):
        box("corrugated", (2.2, 2.2, 2.7), (8.3, 1.12 + level * 2.24, z), tint)
    lamps = ((-9.4, 9.6), (3.5, 9.6), (9.7, 9.6))
    for x, z in lamps:
        rod("metal", v(x, 0, z), v(x, 6, z), 0.13)
        box("light", (0.6, 0.12, 0.6), (x, 6, z), ORANGE, glow=glow_of((1.0, 0.7, 0.4), 30))
        halo((x, 5.6, z), 6, 6, (1.0, 0.6, 0.3), 0.07)
    lot.passers(5)


BUILDINGS = {
    "power_plant": (power_plant, lot.WALL_KINDS, "paving"),
    "factory": (factory, dict(roof="roof"), "paving"),
}

if __name__ == "__main__":
    name = sys.argv[1]
    build, swaps, ground = BUILDINGS[name]
    # Neither building has ads, but the light needs some to be set.
    lot.start("evernoon", swaps, ground)
    build()
    lot.finish(name, int(sys.argv[2]) if len(sys.argv) > 2 else 64)
