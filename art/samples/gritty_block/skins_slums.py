"""The other looks of the Slums: a pipeline, a tower that fell over, a camp under a billboard, a scrap yard."""

import math

import block as b
import lot
import numpy as np
import parts as p
import slums as first
from block import SODIUM, UP, WARM, X, Z, box, cable, car, dice, lathe, rod
from lot import v
from skins import Y, floor, people, skin
from slums import FIRE, PAINT, SCRAP, container, fire, ladder, shack, shade, tarp, tent

RUST = (0.5, 0.42, 0.36)


def camp_fire(x, z, y=Y):
    fire((x, y, z))
    lot.halo((x, y + 1.2, z), 9, 7, FIRE, 0.13)


def junk(count, x0, z0, x1, z1):
    for _ in range(count):
        spot = v(dice.uniform(x0, x1), Y + 0.08, dice.uniform(z0, z1))
        size = (dice.uniform(0.3, 1.2), dice.uniform(0.08, 0.3), dice.uniform(0.2, 0.7))
        box(dice.choice(SCRAP), size, spot, shade(dice.choice(PAINT)), dice.random() * 3, cell=2)
    for _ in range(count // 5):
        b.rubbish(v(dice.uniform(x0, x1), Y, dice.uniform(z0, z1)), dice.randint(4, 7))


def pile(at, floors, wide=3.4, deep=3.6):
    """Rooms on top of rooms. Returns the height of the roof."""
    y = at[1]
    for i in range(floors):
        high = dice.uniform(2.2, 2.5)
        spot = v(at[0] + dice.uniform(-0.3, 0.3), y, at[2] + dice.uniform(-0.3, 0.3))
        shack(spot, wide * dice.uniform(0.92, 1.05), deep * dice.uniform(0.92, 1.05), high, i == floors - 1 or dice.random() < 0.25)
        y += high + 0.06
    return y


def bulbs(a, c, count=14, sag=1.0):
    p.string_lights(v(*a), v(*c), sag, WARM, count)


def cables(count, x0=8, z0=8, x1=37, z1=36, low=4, high=11):
    for _ in range(count):
        a = (dice.uniform(x0, x1), dice.uniform(low, high), dice.uniform(z0, z1))
        c = (a[0] + dice.uniform(-9, 9), dice.uniform(low, high), a[2] + dice.uniform(-9, 9))
        cable(a, c, dice.uniform(0.5, 1.5), 0.045, 9)


@skin("slums")
def pipeline_shacks():
    """Homes on, under and between two pipelines that carry someone else's water."""
    for z, y, radius in ((12.5, 6.4, 2.0), (27, 4.2, 1.6)):
        rod("metal", (-6.4, y, z), (52.4, y, z), radius * 2, RUST, 18)
        for x in range(-4, 52, 7):
            ring = v(x, y, z)
            rod("metal", ring - X * 0.18, ring + X * 0.18, radius * 2 + 0.5, shade(RUST, 0.8, 1), 18)
        for x in range(-1, 52, 7):
            for s in (-1, 1):
                rod("concrete", (x, 0, z + s * radius * 0.7), (x, y - radius * 0.4, z + s * radius * 0.7), 0.6, (0.7, 0.68, 0.64), 8)
            box("concrete", (0.8, 0.5, radius * 2.2), (x, y - radius - 0.1, z), (0.7, 0.68, 0.64), cell=1)
        # Rooms and walkways on top of the pipe.
        top = y + radius - 0.15
        for x in range(9, 38, 4):
            if dice.random() < 0.8:
                pile((x, top, z), dice.choice([1, 1, 2] if z > 20 else [1, 2, 2, 3]), 3.2, 2.9)
        for i in range(10):
            box("metal", (3.0, 0.1, 1.1), (8.6 + 3.1 * i, top + 0.1, z + 2.1), shade((0.5, 0.4, 0.33)), cell=1.2)
        rod("metal", (7, top + 1.2, z + 2.6), (39, top + 1.2, z + 2.6), 0.06, (0.45, 0.35, 0.3))
        for i in range(17):
            rod("metal", (7 + 2 * i, top + 0.1, z + 2.6), (7 + 2 * i, top + 1.2, z + 2.6), 0.05, (0.45, 0.35, 0.3))
        bulbs((7, top + 2.8, z + 2.4), (22, top + 2.7, z + 2.4), 11, 0.3)
        bulbs((22, top + 2.7, z + 2.4), (38, top + 2.8, z + 2.4), 11, 0.3)
        people(5, 8, z + 1.9, 37, z + 2.3, top + 0.12, [None])
        for x in (13, 26.4):
            ladder(v(x, Y, z + 2.7), top)
    # The leak: everyone comes here with buckets.
    rod("metal", (31, 4.2, 28.4), (31, 3.2, 29.4), 0.7, shade(RUST, 0.8, 1), 12)
    for i in range(5):
        rod("light", (31 + dice.uniform(-0.12, 0.12), 3.1, 29.4), (31 + dice.uniform(-0.3, 0.3), 0.3, 29.9), 0.1, (0.3, 0.36, 0.4))
    floor("water", 29.4, 29, 32.8, 31.6, Y + 0.05, 1, (0.03, 0.12, 0.14))
    lot.queue([(33, Y, 30.4), (37.4, Y, 30.6), (37.4, Y, 33)], 9, [None])
    for x in (33.4, 34.6, 36):
        lathe("cloth", [(0.16, 0), (0.2, 0.4), (0.18, 0.4), (0.15, 0.1)], v(x, Y, 31.3), 10, dice.choice([(0.1, 0.3, 0.6), (0.6, 0.2, 0.1)]))
    # Homes between and in front of the pipes.
    for x in (9.4, 13.4, 17.4, 21.4, 25.4, 29.4, 33.4, 37):
        if x != 21.4:
            pile((x, Y, 19.4), dice.choice([1, 2, 2, 3]))
    for x, z, floors in ((9.2, 34.6, 2), (13, 34.4, 3), (16.8, 34.8, 2), (20.6, 34.4, 1)):
        pile((x, Y, z), floors)
    for x, z in ((25.4, 34.2), (35.4, 36.6), (22, 23.6)):
        camp_fire(x, z)
    for x, z, turn in ((28.6, 35.4, 0.6), (24, 37, 2.1), (32, 34.4, 1.2)):
        tent((x, Y, z), turn, shade((0.3, 0.36, 0.3)))
    p.cart((29.6, Y, 37.8), (0.45, 0.3, 0.2))
    junk(26, 22, 30.5, 38, 38.6)
    people(20, 21, 31, 38, 38.4, umbrellas=[None, None, (0.08, 0.08, 0.09)])
    cables(14)
    p.billboard((24, 20, 9), 12, 3, True, 9)
    p.tall_ad((38.6, 9.6, 19.6), 2.6, 9, 3, False, 0.3)
    p.neon("EVERWIRE", (22.6, 12.4, 15.6), True, (0.12, 1.0, 0.35), 1.1, dead=0.12)


@skin("slums")
def collapsed_tower():
    """Half of an office tower fell over. People moved into both halves."""
    grey = (0.85, 0.83, 0.8)

    def room(at, way, out, long, high):
        """One bay of a floor: scrap, a tarp, or an open side with a light."""
        kind = dice.random()
        if kind < 0.6:
            box(dice.choice(SCRAP), abs(way) * long + abs(out) * 0.08 + UP * high, at + UP * high / 2, shade(dice.choice(PAINT), 0.6, 1), cell=1.2)
            if long > 1.5 and dice.random() < 0.7:
                first.window(at - way * 0.45 + out * 0.06 + UP * 1.1, way, out)
        elif kind < 0.76:
            tarp(at - way * long / 2 + UP * high, way * long, out * 0.7 - UP * 1.6)
        elif kind < 0.92:
            glow = dice.choice([WARM, FIRE, b.TUBE])
            box("light", (0.16, 0.16, 0.16), at - out * 1.4 + UP * 2.4, glow, glow=tuple(k * 90 for k in glow))
            b.person(at - out * 0.5)

    # The half that stands. Its broken side slopes down towards the camera.
    at = v(14, 0, 14)
    for level in range(9):
        y = 3.3 * level
        reach = 13 - max(0, level - 3) * 1.7
        for i in range(6):
            for j in range(6):
                x, z = -5.5 + 2.2 * i, -5.5 + 2.2 * j
                if x + z + 11 > reach * 1.7 + dice.uniform(-1, 1):
                    continue
                box("concrete", (2.2, 0.32, 2.2), at + v(x, y + 3.1, z), shade(grey, 0.9, 1.05), cell=1.1)
                if i % 2 == 0 and j % 2 == 0:
                    box("concrete", (0.5, 3.3, 0.5), at + v(x, y + 1.65, z), grey, cell=1.2)
                if x + z + 15.4 > reach * 1.7 or i == 5 or j == 5:
                    if i == 5 or dice.random() < 0.5:
                        room(at + v(x + 1.05, y, z), -Z, X, 2.1, 2.9)
                    if j == 5 or dice.random() < 0.5:
                        room(at + v(x, y, z + 1.05), X, Z, 2.1, 2.9)
                    for _ in range(2):
                        foot = at + v(x + 1, y + 3.1, z + dice.uniform(-1, 1))
                        rod("metal", foot, foot + v(dice.uniform(0.4, 1.3), dice.uniform(-0.6, 0.3), dice.uniform(-0.3, 0.3)), 0.05, (0.5, 0.3, 0.2))
    box("concrete", (5, 27, 5), at + v(-3.4, 13.5, -3.4), (0.5, 0.48, 0.45), cell=3)
    # The half that fell: the same floors, tipped over along the front of the lot.
    lean, base = 0.3, v(20.5, 0.6, 30.6)
    along = v(math.cos(lean), -math.sin(lean) * 0.55, 0.0)
    along /= np.linalg.norm(along)
    up = np.cross(Z, along)
    for i in range(6):
        middle = base + along * (3.3 * i - 7) + up * 3.4
        for j in range(4):
            spot = middle + Z * (2.3 * j - 3.4)
            half = [up * 4.0, Z * 1.13, along * 0.16]
            for a, c, n in ((0, 1, 2), (1, 2, 0), (2, 0, 1)):
                for s in (-1, 1):
                    q, r, t = half[a], half[c], half[n] * s
                    points = [spot + t - q - r, spot + t + q - r, spot + t + q + r, spot + t - q + r]
                    b.quad("concrete", *(points if s > 0 else points[::-1]), shade(grey, 0.8, 1.0))
        if i < 5:
            for level in (0.3, 3.0, 5.6):
                spot = middle + along * 1.65 - up * 3.4 + up * level + Z * 4.7
                if dice.random() < 0.75:
                    box(dice.choice(SCRAP), (2.9, 2.3, 0.1), spot + UP * 0.9, shade(dice.choice(PAINT), 0.6, 1), 0, 0.0, cell=1.2)
                    if dice.random() < 0.7:
                        first.window(spot + v(-0.4, 0.7, 0.08), X, Z)
            if dice.random() < 0.8:
                shack(middle + along * 1.65 + up * 3.7 + Z * dice.uniform(-2, 2) - UP * 0.3, 3, 3, 2.1)
    # Rubble where the two halves came apart.
    for _ in range(130):
        t, far = dice.uniform(0, math.tau), dice.uniform(0, 1) ** 0.6 * 8
        spot = v(22 + far * math.cos(t), 0, 21.6 + far * 0.62 * math.sin(t))
        size = dice.uniform(0.4, 1.9)
        spot[1] = max(0.2, 3.2 - far * 0.42 - size * 0.3)
        box("concrete", (size, size * dice.uniform(0.25, 0.8), size * dice.uniform(0.5, 1)), spot, shade(grey, 0.6, 1.0), dice.random() * 3, dice.uniform(-0.6, 0.6), cell=1.4)
    for _ in range(26):
        foot = v(dice.uniform(15.5, 28), dice.uniform(0.6, 3), dice.uniform(17.5, 26))
        rod("metal", foot, foot + v(dice.uniform(-1, 1), dice.uniform(0.8, 2.2), dice.uniform(-1, 1)), 0.06, (0.5, 0.3, 0.2))
    for x, z, floors in ((28, 10, 3), (31.8, 9.6, 4), (35.8, 10, 2), (28.2, 14.6, 2), (32, 14.4, 2), (36, 14.6, 3), (33, 19, 2), (36.8, 19, 1), (36.6, 23.4, 2)):
        pile((x, Y, z), floors)
    for x, z in ((34.6, 32), (31, 26), (9.6, 37.2)):
        camp_fire(x, z)
    for x, z, turn in ((36.8, 35, 0.5), (33, 36.2, 1.9), (36.6, 28.8, 2.7)):
        tent((x, Y, z), turn, shade((0.4, 0.34, 0.2)))
    junk(24, 30, 26, 38, 38.6)
    people(18, 30, 26, 38, 38.4, umbrellas=[None])
    people(6, 8, 36.8, 28, 38.4, umbrellas=[None])
    bulbs((21, 9, 22), (36, 6.4, 24), 14, 1.4)
    bulbs((21, 8, 26), (37, 5.6, 30), 16, 1.4)
    cables(12)
    p.billboard((34, 17.6, 9.4), 11, 1, True, 8)
    p.tall_ad((9.8, 14, 20.75), 2.8, 11, 1, True, 0.1)
    p.neon("TRES SOMBRAS", (20.9, 17.4, 8.6), False, (1.0, 0.35, 0.1), 0.95, dead=0.12)


@skin("slums")
def billboard_camp():
    """A billboard as big as a building. It is the best roof in the area, and it is always on."""
    # Two huge ads back to back on one steel frame, with homes hung in the frame behind them.
    p.wide_ad(v(24, 19, 12.2), 25, 0, True)
    p.tall_ad(v(12.6, 15.4, 28), 7.5, 19, 0, False, 0.1)
    for x in (12.4, 18.2, 24, 29.8, 35.6):
        for z in (7.6, 11.2):
            rod("metal", (x, 0, z), (x, 25, z), 0.42, RUST, 6)
        for k in range(6):
            y = 4 * k
            rod("metal", (x, y, 7.6), (x, y + 4, 11.2), 0.16, RUST)
            if x < 35:
                rod("metal", (x, y, 11.2), (x + 5.8, y + 4, 11.2), 0.16, RUST)
                rod("metal", (x, y + 4, 11.2), (x + 5.8, y + 4, 11.2), 0.2, RUST)
    for z in (24.6, 28, 31.4):
        for x in (8.4, 12):
            rod("metal", (x, 0, z), (x, 25, z), 0.36, RUST, 6)
        for k in range(6):
            rod("metal", (8.4, 4 * k, z), (12, 4 * k + 4, z), 0.15, RUST)
    for level in (0, 1, 2):
        for x in (15.2, 21, 26.8, 32.6):
            if dice.random() < 0.85:
                shack((x, 0.2 + level * 3.6, 9.4), 4.6, 3.4, 2.5, level == 2)
                if level:
                    box("metal", (5.6, 0.14, 4.4), (x, level * 3.6 + 0.1, 9.8), shade((0.5, 0.4, 0.33)), cell=1.2)
    for z in (26.3, 29.7):
        for level in range(2):
            shack((10.2, 0.2 + level * 2.7, z), 3, 3, 2.4, level == 1)
    for x, y0 in ((18, 0), (29.6, 3.6)):
        ladder(v(x, y0, 11.6), 4)
    # The camp in front, lit by the ad.
    shades = [(0.2, 0.34, 0.5), (0.5, 0.42, 0.2), (0.45, 0.18, 0.12), (0.25, 0.36, 0.24), (0.5, 0.48, 0.42)]
    spots = []
    for _ in range(400):
        x, z = dice.uniform(16, 37.4), dice.uniform(16.4, 37.6)
        if all(math.hypot(x - a, z - c) > 3.3 for a, c in [*spots, (22, 24), (31.4, 22), (28, 32), (34.4, 33.6)]):
            spots.append((x, z))
    for i, (x, z) in enumerate(spots):
        if i % 5 == 4:
            shack((x, Y, z), dice.uniform(2.6, 3.2), dice.uniform(2.4, 3), 2.1)
        elif i % 5 == 2:
            for dx in (-1.2, 1.2):
                for dz in (-1.1, 1.1):
                    rod("metal", (x + dx, Y, z + dz), (x + dx, 2.3 - 0.2 * dz, z + dz), 0.06, (0.45, 0.36, 0.3))
            b.drape(v(x - 1.5, 2.6, z - 1.4), X * 3, Z * 2.8 - UP * 0.5, shade(dice.choice(shades)), 0.2)
            box("cloth", (1.8, 0.2, 0.8), (x, 0.32, z), shade(dice.choice(shades)))
        else:
            tent((x, Y, z), dice.uniform(0, 3), shade(dice.choice(shades)))
    for x, z in ((22, 24), (31.4, 22), (28, 32), (34.4, 33.6)):
        camp_fire(x, z)
    for x, z, floors in ((10, 35.6, 2), (10, 14, 3), (9.8, 19, 2), (14.2, 36, 1)):
        pile((x, Y, z), floors)
    for x in (18, 27, 36):
        rod("metal", (x, Y, 19.8), (x, 5.6, 19.8), 0.12, RUST)
        rod("metal", (x, Y, 30), (x, 5.4, 30), 0.12, RUST)
        bulbs((x, 5.5, 19.8), (x, 5.3, 30), 10, 0.8)
    for x in (18, 27):
        bulbs((x, 5.5, 19.8), (x + 9, 5.5, 19.8), 9, 0.7)
        bulbs((x, 5.3, 30), (x + 9, 5.3, 30), 9, 0.7)
    p.cart((25, Y, 28), (0.45, 0.3, 0.2))
    junk(34, 15, 15, 38, 38.4)
    people(34, 15, 15, 38, 38.4, umbrellas=[None, None, (0.08, 0.08, 0.09)])
    lot.halo((24, 14, 14), 34, 22, (1.0, 0.92, 0.78), 0.05)
    p.neon("GOODNIGHT", (34.6, 7.6, 13.6), True, (1.0, 0.8, 0.45), 1.0, dead=0.15)


def wreck(at, along_x, flat=1.0):
    """A stripped car, pressed flat by the ones above it."""
    before = {name: len(items) for name, items in b.quads.items()}
    car(v(*at), along_x, dice.choice([-1, 1]), shade(dice.choice(PAINT), 0.5, 1), False)
    for name, items in b.quads.items():
        kept = []
        for points, *rest in items[before[name]:]:
            if name == "light":
                continue
            points = np.array(points, dtype=float)
            points[:, 1] = at[1] + (points[:, 1] - at[1]) * flat
            kept.append((points, *rest))
        items[before[name]:] = kept


@skin("slums")
def scrap_yard():
    """Homes on a scrap yard, under the crane that feeds them."""
    # Walls of flattened cars.
    for x0, z0, columns, rows, levels in ((9.4, 9.4, 2, 3, 6), (9.6, 26, 2, 2, 4), (30, 34.2, 2, 1, 3), (33.4, 10, 1, 4, 4)):
        for i in range(columns):
            for j in range(rows):
                for k in range(max(1, levels - dice.randint(0, 2))):
                    wreck((x0 + 4.6 * i + dice.uniform(-0.2, 0.2), Y + 0.72 * k - 0.15, z0 + 2.2 * j + dice.uniform(-0.15, 0.15)), True, 0.52)
    # Heaps of scrap.
    for x, z, size, high in ((21, 12, 6, 5), (22, 33, 4.4, 3.4)):
        for _ in range(230):
            t, far = dice.uniform(0, math.tau), dice.random() ** 0.6
            y = Y + high * (1 - far) * dice.uniform(0.8, 1)
            spot = v(x + size * far * math.cos(t), y, z + size * far * 0.85 * math.sin(t))
            long = dice.uniform(0.4, 1.8)
            if dice.random() < 0.3:
                way = v(dice.gauss(0, 1), dice.gauss(0, 0.5), dice.gauss(0, 1))
                rod(dice.choice(["metal", "corrugated"]), spot, spot + way * 0.7, dice.uniform(0.08, 0.3), shade(dice.choice(PAINT)), 6)
            else:
                box(dice.choice(["metal", "corrugated", "metal"]), (long, long * 0.25, long * 0.7), spot, shade(dice.choice(PAINT), 0.6, 1.1), dice.random() * 3, dice.uniform(-0.7, 0.7), cell=1.4)
    # The crane, with a car in its claw.
    foot = v(29, 0, 20.6)
    yellow = (0.85, 0.52, 0.08)
    lot.mast(foot, 2.2, 1.8, 20, 9, yellow)
    box("metal", (2.6, 2.2, 2.6), foot + UP * 21, yellow, cell=1)
    b.pane(foot + v(-1.1, 20.5, 1.33), X, 2.2, 1.3, True, WARM, Z, 0.99)
    tip, tail = foot + v(-17, 23.4, 1.5), foot + v(7, 23.4, -0.6)
    for y in (0, 1.4):
        rod("metal", tail + UP * y * 0.6, tip + UP * y * 0.1, 0.24, yellow)
    for i in range(20):
        a, c = tail + (tip - tail) * i / 20, tail + (tip - tail) * (i + 1) / 20
        lift = (0.84 - 0.7 * i / 20) * UP
        rod("metal", a, c + lift, 0.09, yellow)
        rod("metal", a, a + lift, 0.09, yellow)
    rod("metal", foot + UP * 22, foot + UP * 27, 0.3, yellow)
    for end in (tip, tail):
        rod("metal", foot + UP * 27, end + UP * 0.4, 0.06, (0.3, 0.3, 0.3))
    box("concrete", (2.4, 2, 2), tail - UP * 0.8, (0.7, 0.7, 0.68), cell=1)
    hook = tail + (tip - tail) * 0.72
    rod("metal", hook, hook - UP * 9, 0.06, (0.3, 0.3, 0.3))
    lathe("metal", [(0.2, 0.8), (1.1, 0.3), (1.1, 0)], hook - UP * 9.8, 14, (0.35, 0.3, 0.27))
    wreck(hook - UP * 11.6, True)
    for spot in (tip, foot + UP * 27):
        box("light", (0.35, 0.35, 0.35), spot + UP * 0.7, (1, 0.15, 0.1), glow=(3, 0.3, 0.15))
        lot.halo(spot, 5, 5, (1.0, 0.1, 0.06), 0.16)
    for s in (-0.8, 0.8):
        lamp = foot + v(s, 19.4, 1.7)
        box("light", (0.5, 0.35, 0.12), lamp, SODIUM, glow=tuple(k * 90 for k in SODIUM))
    # Homes made from what is left: containers, buses and rooms on top.
    for i, (x, z, along) in enumerate(((13, 18.4, True), (13.4, 21.2, True), (37, 27.4, False), (16.4, 36.6, True))):
        for k in range((2, 1, 2, 1)[i]):
            container(v(x + dice.uniform(-0.3, 0.3), Y + 2.62 * k, z), along, shade(dice.choice(PAINT)))
        shack((x, Y + 2.62 * (2, 1, 2, 1)[i], z), 3.4, 2.3, 2.1)
    for x, z, floors in ((22, 20.6, 2), (25.4, 14.6, 1), (37, 20.4, 2), (9, 37, 1), (21.4, 25, 1)):
        pile((x, Y, z), floors)
    for x, z in ((27.4, 28), (17.6, 29.6), (34, 31)):
        camp_fire(x, z)
    for x, z, along in ((25, 36.6, True), (31.6, 25, False), (23.4, 28.6, True)):
        wreck((x, Y - 0.15, z), along)
    for x, z, turn in ((29.6, 30.6, 0.6), (20.4, 29.4, 2.0)):
        tent((x, Y, z), turn, shade((0.35, 0.33, 0.22)))
    for x, z in ((26.6, 32.6), (36.6, 37)):
        for i in range(5):
            lathe("cloth", [(0.2, 0), (0.46, 0.02), (0.5, 0.14), (0.46, 0.26), (0.2, 0.28)], v(x, Y + i * 0.28, z), 12, (0.06, 0.06, 0.06))
    p.cart((34, Y, 37.8), (0.45, 0.3, 0.2))
    junk(40, 16, 23, 38, 38.4)
    people(22, 16, 23, 38, 38.4, umbrellas=[None])
    bulbs((16, 6, 24), (37, 6.6, 26), 18, 1.6)
    bulbs((16, 5, 31), (37, 6, 32), 18, 1.6)
    cables(8)
    p.billboard((14, 19, 9), 11, 2, True, 9)
    p.tall_ad((35.95, 9, 12.6), 2.8, 11, 2, False, 0.4)
    p.neon("SCRAP", (22, 8.6, 22.8), True, (1.0, 0.45, 0.06), 1.7, False, False, dead=0.1)
