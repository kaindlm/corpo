"""Builds the slums: container stacks, an unfinished tower people moved into, and shacks around fires.

Run: python art/samples/gritty_block/slums.py [light samples per point]
"""

import math

import numpy as np
import parts as p
from block import (
    COLD, TUBE, UMBRELLAS, UP, WARM, X, Z, box, cable, car, cooler, dice, drape, lathe, pane, person, quad, rod, rubbish, sheet,
    streets,
)  # fmt: skip

PAINT = [(0.62, 0.2, 0.12), (0.2, 0.36, 0.45), (0.6, 0.45, 0.16), (0.3, 0.42, 0.3), (0.55, 0.53, 0.48), (0.42, 0.24, 0.17)]
SCRAP = ["corrugated", "metal", "corrugated", "cloth", "concrete"]
FIRE = (1.0, 0.42, 0.1)


def shade(tint, low=0.7, high=1.15):
    k = dice.uniform(low, high)
    return tuple(c * k for c in tint)


def tarp(corner, across, down):
    drape(np.array(corner, dtype=float), across, down, shade(dice.choice([(0.18, 0.32, 0.5), (0.45, 0.4, 0.3), (0.2, 0.35, 0.25), (0.5, 0.2, 0.13)])), 0.16)


def window(at, along, out, wide=0.9, high=0.8):
    """A hole cut in a wall, with a rough frame."""
    lit = dice.random() < 0.6
    pane(at + out * 0.03, along, wide, high, lit, dice.choice([WARM, WARM, TUBE, COLD, FIRE]), out)
    for y in (0, high):
        box("metal", np.abs(along) * (wide + 0.15) + np.abs(out) * 0.1 + UP * 0.08, at + along * wide / 2 + UP * y + out * 0.05, (0.4, 0.35, 0.3), cell=9)


def container(at, long_x, tint):
    """A shipping container someone lives in, 6 by 2.6 by 2.4 metres. at is the middle of its floor."""
    along, over = (X, Z) if long_x else (Z, X)
    size = np.abs(along) * 6 + np.abs(over) * 2.4 + UP * 2.55
    box("corrugated", size, at + UP * 1.3, tint, cell=1.2)
    for s in (-1, 1):
        for t in (-1, 1):
            box("metal", (0.18, 2.62, 0.18), at + along * s * 2.95 + over * t * 1.16 + UP * 1.31, shade(tint, 0.5, 0.7), cell=2)
        for y in (0.08, 2.55):
            box("metal", np.abs(along) * 6 + np.abs(over) * 0.14 + UP * 0.16, at + over * s * 1.17 + UP * y, shade(tint, 0.5, 0.7), cell=2)
    for way, out, half, deep in ((X, Z, 3 if long_x else 1.2, 1.2 if long_x else 3), (-Z, X, 1.2 if long_x else 3, 3 if long_x else 1.2)):
        face = at + out * deep
        if half > 2:
            for x in dice.sample([-2.4, -1.1, 0.4, 1.5], dice.randint(1, 3)):
                window(face + way * x + UP * 1.0, way, out)
            if dice.random() < 0.6:
                box("metal", np.abs(way) * 0.85 + np.abs(out) * 0.08 + UP * 1.9, face + way * -0.3 + UP * 1.0, shade((0.4, 0.35, 0.3)), cell=1)
            if dice.random() < 0.3:
                cooler(face + way * 2.2 + UP * 0.8, way, out)
            if dice.random() < 0.45:
                tarp(face + way * dice.uniform(-2.6, -0.8) + UP * 2.5, way * 2.4, out * 1.5 - UP * 0.7)
        else:
            for s in (-0.55, 0.55):
                box("metal", np.abs(way) * 1.05 + np.abs(out) * 0.07 + UP * 2.2, face + way * s + UP * 1.3, shade(tint, 0.75, 0.95), cell=1)
                rod("metal", face + way * s * 0.6 + out * 0.08 + UP * 0.3, face + way * s * 0.6 + out * 0.08 + UP * 2.3, 0.05)


def ladder(at, high, along=X):
    at = np.array(at, dtype=float)
    for s in (-0.22, 0.22):
        rod("metal", at + along * s, at + along * s + UP * high, 0.06, (0.5, 0.4, 0.3))
    for i in range(int(high / 0.4)):
        rod("metal", at - along * 0.22 + UP * (0.3 + 0.4 * i), at + along * 0.22 + UP * (0.3 + 0.4 * i), 0.045, (0.5, 0.4, 0.3))


def shack(at, wide, deep, high, roof=True):
    """One room of scrap panels under a tilted sheet of tin. at is the middle of its floor."""
    at = np.array(at, dtype=float)
    for way, out, long, far in ((X, Z, wide, deep), (-Z, X, deep, wide), (-X, -Z, wide, deep), (Z, -X, deep, wide)):
        x = -long / 2
        while x < long / 2 - 0.05:
            part = min(dice.uniform(0.7, 1.5), long / 2 - x)
            tall = high * dice.uniform(0.94, 1.05)
            size = np.abs(way) * part + np.abs(out) * 0.07 + UP * tall
            tint = shade(dice.choice(PAINT + [(0.6, 0.5, 0.4)] * 3), 0.6, 1.1)
            box(dice.choice(SCRAP), size, at + way * (x + part / 2) + out * (far / 2 + dice.uniform(-0.03, 0.05)) + UP * tall / 2, tint, cell=1.2)
            x += part
        if out[0] + out[2] > 0:
            window(at + way * dice.uniform(-long * 0.35, long * 0.1) + out * (far / 2 + 0.06) + UP * high * 0.42, way, out)
            if dice.random() < 0.5:
                box("cloth", np.abs(way) * 0.8 + np.abs(out) * 0.05 + UP * 1.8, at + way * long * 0.3 + out * (far / 2 + 0.08) + UP * 0.95, shade(dice.choice(PAINT)), cell=0.9)
    if roof:
        lift = dice.uniform(0.2, 0.6)
        a = at + (-wide / 2 - 0.35, high, deep / 2 + 0.4)
        count = max(2, round(wide / 1.1))
        for i in range(count):
            step = X * (wide + 0.7) / count
            up = UP * (lift + dice.uniform(-0.03, 0.05))
            low, back = a + step * i, a + step * i - Z * (deep + 0.8) + up
            tint = shade(dice.choice([(0.7, 0.6, 0.52), (0.5, 0.35, 0.27), (0.6, 0.62, 0.62), (0.3, 0.4, 0.45)]))
            sheet("corrugated", low, low + step * 1.05, back + step * 1.05, back, 1.1, tint)
            sheet("corrugated", low - UP * 0.05 + step * 1.05, low - UP * 0.05, back - UP * 0.05, back + step * 1.05 - UP * 0.05, 2, tint)
        for _ in range(3):
            spot = at + (dice.uniform(-0.4, 0.4) * wide, high + lift * 0.5 + 0.22, dice.uniform(-0.35, 0.35) * deep)
            if dice.random() < 0.6:
                lathe("cloth", [(0.12, -0.12), (0.36, -0.12), (0.4, 0.02), (0.34, 0.12), (0.14, 0.1)], spot, 10, (0.07, 0.07, 0.07))
            else:
                box("concrete", (0.4, 0.2, 0.25), spot, (0.7, 0.6, 0.5), dice.random() * 3)
    if dice.random() < 0.5:
        rod("metal", at + (wide * 0.3, high, -deep * 0.2), at + (wide * 0.3, high + 1.6, -deep * 0.2), 0.16, (0.35, 0.3, 0.27), 6)


def containers():
    """Three rows of containers stacked five high, no two floors lined up."""
    at = p.LEFT
    for level in range(6):
        y = GROUND + level * 2.65
        for row in range(5 if level < 4 else 3):
            for part in range(2):
                if level and dice.random() < 0.06 * level:
                    continue
                push = dice.uniform(-0.5, 0.5) if level else 0
                if (level + (row > 2)) % 3 == 1 and row in (0, 1, 2, 3):
                    x, z = -5.6 + (row * 2 + part) % 5 * 2.6, 3.6 if row < 2 else -3.4
                    if row in (0, 1, 2) and part == 0 or row == 3:
                        container(at + (x, y, z + push), False, shade(dice.choice(PAINT)))
                    continue
                container(at + (-3.4 + part * 6.4 + push, y, 5.6 - row * 2.7), True, shade(dice.choice(PAINT)))
    top = GROUND + 6 * 2.65
    for x, z in ((-4, 4.6), (1.4, 4.9), (4.4, 1.2), (-1.4, 0.4)):
        shack(at + (x, top - (0 if z > 0 else 0), z), dice.uniform(2.8, 3.8), dice.uniform(2.4, 3.2), 2.1)
    for x, base, high in ((-6.7, 0, 5.4), (0.0, 2.8, 5.4), (5, 5.4, 5.4), (-3, 8, 5.4), (2.2, 10.6, 5.4)):
        ladder(at + (x, GROUND + base, 7.35), high)
    # Planks and rails that work as streets above the street.
    for y in (5.45, 10.75):
        box("metal", (13.5, 0.1, 1.1), at + (0, GROUND + y - 0.1, 7.6), (0.5, 0.4, 0.33), cell=1.2)
        rod("metal", at + (-6.7, y + 1.1, 8.1), at + (6.7, y + 1.1, 8.1), 0.06, (0.45, 0.35, 0.3))
        for i in range(10):
            foot = at + (-6.7 + i * 1.49, y, 8.1)
            rod("metal", foot, foot + UP * 1.1, 0.05, (0.45, 0.35, 0.3))
        for x in (-6, -3.2, -0.4, 2.4, 5.2):
            bulb = at + (x, y + 2.3, 7.7)
            rod("light", bulb, bulb - UP * 0.16, 0.13, WARM, 6, glow=tuple(c * 80 for c in WARM))
        cable(at + (-6.7, y + 2.4, 7.7), at + (6.7, y + 2.4, 7.7), 0.1, 0.03)
        for x in (-5, -1.5, 3.4):
            person(at + (x + dice.uniform(-1, 1), GROUND + y - 0.05, 7.6))


def ruin():
    """A tower that was never finished. People have walled in the floors with whatever they found."""
    at = p.BACK
    grey = (0.85, 0.83, 0.8)
    columns = [(x, z) for x in (-5.6, -1.9, 1.9, 5.6) for z in (-6.4, -2.1, 2.1, 6.4)]
    for floor in range(9):
        y = 3.4 * floor
        broken = floor >= 6
        gone = {6: 1, 7: 3, 8: 5}.get(floor, 0)
        for x, z in columns:
            if broken and x + z > 13 - gone * 2.4:
                continue
            high = 3.4 if floor < 8 else dice.uniform(0.8, 2.6)
            box("concrete", (0.55, high, 0.55), at + (x, y + high / 2, z), grey, cell=1.2)
            if floor == 8:
                for a in (-0.15, 0.15):
                    for c in (-0.15, 0.15):
                        foot = at + (x + a, y + high, z + c)
                        rod("metal", foot, foot + (dice.uniform(-0.2, 0.2), dice.uniform(0.6, 1.5), dice.uniform(-0.2, 0.2)), 0.05, (0.5, 0.3, 0.2))
        for i in range(6):
            for j in range(7):
                x, z = -5 + i * 2.05, -6 + j * 2.0
                if floor == 8 or broken and x + z > 11.5 - gone * 2.2 + dice.uniform(-0.8, 0.8):
                    continue
                box("concrete", (2.05, 0.32, 2.0), at + (x, y + 3.4 - 0.16, z), shade(grey, 0.9, 1.05), cell=1.1)
        if floor == 8:
            break
        for way, out, long, far in ((X, Z, 12, 6.6), (-Z, X, 13.6, 5.8)):
            x = -long / 2
            while x < long / 2 - 0.4:
                part = min(dice.uniform(0.9, 2.2), long / 2 - x)
                spot = at + way * (x + part / 2) + out * (far - 0.35) + UP * y
                if broken and spot[0] - at[0] + spot[2] - at[2] > 10 - gone * 2.2:
                    x += part
                    continue
                kind = dice.random()
                tint = shade(dice.choice(PAINT + [(0.6, 0.52, 0.42)] * 2), 0.6, 1.0)
                if kind < 0.62:
                    tall = dice.choice([3.05, 3.05, 1.2, 2.2])
                    box(dice.choice(SCRAP), np.abs(way) * part + np.abs(out) * 0.08 + UP * tall, spot + UP * tall / 2, tint, cell=1.2)
                    if tall > 2 and part > 1.2:
                        window(spot - way * 0.45 + out * 0.06 + UP * 1.1, way, out)
                elif kind < 0.78:
                    tarp(spot - way * part / 2 + UP * 3, way * part, out * 0.7 - UP * 1.6)
                elif kind < 0.9:
                    glow = dice.choice([WARM, FIRE, TUBE])
                    box("light", (0.16, 0.16, 0.16), spot - out * 1.4 + UP * 2.6, glow, glow=tuple(c * 90 for c in glow))
                    person(spot - out * 0.5)
                x += part
    # A core wall behind, so the open floors are not see-through.
    box("concrete", (7, 27, 7), at + (-1, 13.5, -1), (0.5, 0.48, 0.45), cell=3)
    for x, y in ((3.4, 0), (-2.4, 6.8), (2.0, 13.6)):
        ladder(at + (x, y, 6.9), 6.8)


def shacks():
    """Rooms piled on rooms, with alleys between them."""
    at = p.RIGHT
    for x in range(4):
        for z in range(3):
            floors = dice.choice([2, 3, 3, 4]) if x < 3 and z < 2 else dice.choice([1, 2, 2])
            y = GROUND
            for floor in range(floors):
                wide, deep, high = dice.uniform(3.0, 3.7), dice.uniform(3.2, 4.0), dice.uniform(2.2, 2.6)
                spot = at + (-5.2 + x * 3.55 + dice.uniform(-0.3, 0.3), y, -4.2 + z * 4.1 + dice.uniform(-0.3, 0.3))
                shack(spot, wide, deep, high, floor == floors - 1 or dice.random() < 0.3)
                y += high + 0.06
    for x, z, high in ((-3.2, 6.6, 4.8), (3.9, 6.6, 2.6)):
        ladder(at + (x, GROUND, z), high)
    # A plastic water tank on a frame.
    spot = at + (5.6, 5.4, -4.2)
    for x in (-0.8, 0.8):
        for z in (-0.8, 0.8):
            rod("metal", spot + (x, -5.4, z), spot + (x, 3.2, z), 0.1, (0.45, 0.35, 0.3))
    lathe("cloth", [(1.0, 3.2), (1.05, 4.0), (1.0, 4.9), (0.4, 5.2), (0, 5.22)], spot, 14, (0.12, 0.2, 0.3))


def fire(at):
    """An oil drum with a fire in it, and people keeping warm."""
    at = np.array(at, dtype=float)
    lathe("metal", [(0.32, 0), (0.34, 0.4), (0.32, 0.86), (0.28, 0.86), (0.28, 0.7)], at, 12, (0.45, 0.28, 0.2))
    for i in range(9):
        t, far = dice.uniform(0, 6.3), dice.uniform(0, 0.2)
        foot = at + (far * math.cos(t), 0.75, far * math.sin(t))
        tip = foot + (dice.uniform(-0.1, 0.1), dice.uniform(0.3, 0.75), dice.uniform(-0.1, 0.1))
        rod("light", foot, tip, 0.13, dice.choice([FIRE, (1, 0.62, 0.2), (1, 0.28, 0.06)]), 4, glow=tuple(c * 70 for c in FIRE))
    for i in range(dice.randint(3, 5)):
        t = i * 1.4 + dice.random()
        person(at + (1.25 * math.cos(t), 0, 1.25 * math.sin(t)), dice.choice([None, None, (0.08, 0.08, 0.09)]))


def tent(at, turn, tint):
    at = np.array(at, dtype=float)
    side = np.array([math.cos(turn), 0, math.sin(turn)])
    front = np.array([-side[2], 0, side[0]])
    top = at + UP * 1.5
    for s in (-1, 1):
        a, c = at + side * s * 1.1 + front * 1.3, at + side * s * 1.1 - front * 1.3
        points = [a, c, top - front * 1.3, top + front * 1.3]
        quad("cloth", *points, tint)
        quad("cloth", *points[::-1], tint)
    quad("cloth", at - side * 1.1 - front * 1.3, at + side * 1.1 - front * 1.3, top - front * 1.3, top - front * 1.3, tint)


def camp():
    """The yard: fires, tents, a dead car, and a pipe that carries someone else's water."""
    y = GROUND
    for x, z in ((27.4, 34.2), (34.4, 29.4), (29.6, 26.4)):
        fire((x, y, z))
    for x, z, turn in ((25, 27.6, 0.5), (24.6, 31, 1.9), (31.4, 36.8, 2.6), (36.6, 34.6, 0.9), (33.4, 33.6, 1.3)):
        tent((x, y, z), turn, shade(dice.choice([(0.2, 0.34, 0.5), (0.5, 0.42, 0.2), (0.45, 0.18, 0.12), (0.25, 0.36, 0.24)])))
    shack((36.6, y, 25.4), 3.2, 2.8, 2.2)
    shack((24.8, y, 37), 3.4, 2.4, 2.2)
    car(np.array([29.8, y - 0.2, 30.4]), True, 1, (0.4, 0.26, 0.2))
    p.cart((36.4, y, 38), (0.45, 0.3, 0.2))
    for x, z in ((23.6, 34.4), (28.4, 38.4), (33.2, 25), (38.4, 28.2), (27, 24.4), (31, 32.6), (38, 31)):
        rubbish(np.array([x, y, z]), dice.randint(5, 9))
    for _ in range(26):
        spot = np.array([dice.uniform(23.5, 38), y + 0.08, dice.uniform(23.5, 38.5)])
        size = (dice.uniform(0.3, 1.2), dice.uniform(0.08, 0.3), dice.uniform(0.2, 0.7))
        box(dice.choice(SCRAP), size, spot, shade(dice.choice(PAINT)), dice.random() * 3, cell=2)
    for _ in range(18):
        person(np.array([dice.uniform(23.8, 38), y, dice.uniform(23.8, 38.4)]), dice.choice([None, None, None, (0.08, 0.08, 0.09), (0.2, 0.25, 0.3)]))
    start, end = np.array([22.9, 4.6, 23.3]), np.array([39.6, 4.6, 23.3])
    rod("metal", start - X * 16, end + X * 22, 1.1, (0.5, 0.42, 0.36), 14)
    for x in (24, 29.5, 35, 39.4, 53.5):
        rod("metal", (x, 0, 23.3), (x, 4.2, 23.3), 0.3, (0.45, 0.4, 0.36), 6)
        lathe_at = np.array([x + 1.4, 4.6, 23.3])
        rod("metal", lathe_at - X * 0.12, lathe_at + X * 0.12, 1.4, (0.42, 0.34, 0.3), 14)
    for z in (27, 31, 35):
        points = cable((22.6, 6.4, z), (38.4, 5, z + dice.uniform(-2, 2)), 1.0, 0.03, 14)
        for q in points[1:-1]:
            if dice.random() < 0.45:
                rod("light", q, q - UP * 0.14, 0.11, WARM, 5, glow=tuple(c * 26 for c in WARM))
            elif dice.random() < 0.5:
                drop, half = dice.uniform(0.5, 0.9), X * 0.3
                for order in (1, -1):
                    quad("cloth", *[q - half - UP * drop, q + half - UP * drop, q + half, q - half][::order], shade(dice.choice(PAINT)))
    rod("metal", (38.4, y, 27), (38.4, 5.2, 27), 0.12)
    rod("metal", (38.4, y, 34), (38.4, 5.2, 34), 0.12)


def build():
    streets()
    containers()
    ruin()
    shacks()
    camp()
    # The ads are the only new things here.
    p.billboard((27.6, 19.5, 11.2), 13, 0, False, 11.5)
    p.tall_ad((22.6, 10.8, 33.6), 3.2, 14, 0, False, 0.15)
    p.tall_ad((10.6, 9.6, 39.3), 3.0, 13, 3, True, 0.3)
    p.neon("GRISTWELL", (22.4, 17.8, 23.4), True, (1.0, 0.4, 0.06), 1.15, dead=0.12)
    for _ in range(16):
        a = p.BACK + (dice.uniform(-5, 6), dice.uniform(6, 22), 6.6)
        c = dice.choice([p.LEFT + (dice.uniform(-6, 6), 18.5, dice.uniform(-6, 2)), p.RIGHT + (dice.uniform(-6, 5), dice.uniform(6, 10), dice.uniform(-3, 4))])
        cable(a, c, dice.uniform(0.6, 1.8), 0.045, 9)
    for spot in ((8, 39), (14, 39.1), (20.6, 39), (39, 12.5), (39, 17), (41, 24), (26, 41)):
        rubbish(np.array([spot[0], 0.17 if spot[0] < 40 and spot[1] < 40 else 0, spot[1]]), dice.randint(6, 10))
    p.traffic([
        (12, 41.6, "+x", (0.45, 0.32, 0.25)), (41.6, 15, "+z", (0.38, 0.3, 0.26), "van"), (21, 49.6, "-x", (0.3, 0.3, 0.28)),
        (44.3, 33, "+z", (0.4, 0.22, 0.16)),
    ])  # fmt: skip
    p.crowd(26, [None, None, *UMBRELLAS[:4]])


GROUND = p.GROUND

if __name__ == "__main__":
    p.run("slums", build, {}, 51)
