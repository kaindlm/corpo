"""Builds the low-middle block: faded panel flats, a motel with outside walkways and a strip of food carts.

Run: python art/samples/gritty_block/low_middle.py [light samples per point]
"""

import numpy as np
import parts as p
from block import (
    COLD, TUBE, UMBRELLAS, UP, WARM, X, Z, balcony, box, cable, car, cooler, dice, dumpster, lamp, lathe, look, pane, person,
    pipes, pole, rod, roof_clutter, rubbish, sheet, shops, streets, tower,
)  # fmt: skip

FADED = [(0.95, 0.78, 0.55), (0.6, 0.75, 0.72), (0.85, 0.85, 0.78), (0.9, 0.62, 0.5)]


def panels(at, wide, deep, floors, tints):
    """Flats made of concrete panels. Every floor and bay has faded or been repaired differently."""
    p.ground_floor(at, wide + 0.4, deep + 0.4, shops)
    base = at + UP * 4.5
    for floor in range(floors):
        tint = tuple(c * dice.uniform(0.85, 1.05) for c in tints[floor % len(tints)])
        style = look(
            mat="plaster" if dice.random() < 0.8 else "concrete", tint=tint, trim="concrete", bay=2.8, opening=(0.6, 1.5),
            depth=0.2, lit=0.55, boarded=0.03, frame=dice.choice([(0.7, 0.7, 0.66), (0.35, 0.3, 0.26)]), lamps=(4, 3, 4, 3),
            ledges=floor % 3 == 1, shuttered=0.1, parapet=floor == floors - 1,
        )  # fmt: skip
        tower(base + UP * 3 * floor, (wide, deep), 1, style, False)
    for along, out, long, start in ((X, Z, wide, (-wide / 2, 0, deep / 2)), (-Z, X, deep, (wide / 2, 0, deep / 2))):
        corner = base + start
        for floor in range(floors + 1):
            size = np.abs(along) * long + np.abs(out) * 0.1 + UP * 0.12
            box("concrete", size, corner + along * long / 2 + UP * 3 * floor + out * 0.03, (0.6, 0.6, 0.6), cell=2)
        for i in range(round(long / 2.8) + 1):
            size = np.abs(along) * 0.12 + np.abs(out) * 0.1 + UP * floors * 3
            box("concrete", size, corner + along * 2.8 * i + UP * floors * 1.5 + out * 0.03, (0.55, 0.55, 0.55), cell=2.5)
        for floor in range(floors):
            for i in range(round(long / 2.8)):
                spot = corner + along * 2.8 * (i + 0.5) + UP * 3 * floor
                kind = dice.random()
                if kind < 0.3 and floor % 3 != 1:
                    cooler(spot + UP * 0.45, along, out)
                elif kind < 0.42:
                    balcony(spot + UP * 0.45, along, out, 1.7)
        pipes(corner, along, out, long, floors * 3)


def dishes(at, wide, deep, count):
    for _ in range(count):
        spot = at + (dice.uniform(-wide, wide) * 0.45, 0, dice.uniform(-deep, deep) * 0.45)
        rod("metal", spot, spot + UP * 1.5, 0.07)
        lathe("metal", [(0.03, 0), (0.35, 0.08), (0.6, 0.27)], spot + UP * 1.4, 12, (0.95, 0.95, 0.9))
        lathe("metal", [(0.6, 0.27), (0.35, 0.1), (0.03, 0.03)], spot + UP * 1.41, 12, (0.95, 0.95, 0.9))


def motel():
    """Three floors of doors that open onto walkways."""
    at = p.RIGHT
    teal, peach = (0.35, 0.62, 0.6), (1.0, 0.72, 0.52)
    for along, out, start, wide in ((X, Z, (-7, 0, 4.6), 14), (-Z, X, (5.6, 0, 6), 12)):
        corner = at + start
        for floor in range(4):
            low = corner + UP * 3.1 * floor
            sheet("plaster", low, low + along * wide, low + along * wide + UP * 3.1, low + UP * 3.1, 1.0, peach)
            slab = np.abs(along) * (wide + 1.4) + np.abs(out) * 1.5 + UP * 0.2
            if floor:
                box("concrete", slab, low + along * wide / 2 + out * 0.75, cell=1.2)
            for i in range(round(wide / 2.8)):
                spot = low + along * (2.8 * i + 0.5) + out * 0.04
                box("metal", np.abs(along) * 0.95 + np.abs(out) * 0.08 + UP * 2.1, spot + along * 0.3 + UP * 1.15, teal, cell=1.2)
                box("light", np.abs(along) * 0.2 + np.abs(out) * 0.12 + UP * 0.2, spot + along * 0.3 + UP * 2.45, WARM, glow=tuple(c * 45 for c in WARM))
                pane(spot + along * 1.0 + UP * 0.8, along, 1.15, 1.3, dice.random() < 0.6, dice.choice([WARM, TUBE, COLD]), out)
            if floor:
                edge = low + out * 1.45
                for i in range(round(wide / 0.5) + 1):
                    foot = edge + along * wide * i / round(wide / 0.5)
                    rod("metal", foot, foot + UP * 1.05, 0.04, teal)
                rod("metal", edge + UP * 1.05, edge + along * wide + UP * 1.05, 0.07, teal)
                for i in range(5):
                    foot = edge + along * wide * i / 4
                    rod("metal", foot - UP * 3.1, foot + UP * (3.1 if floor == 3 else 0), 0.12, teal)
            for _ in range(2 if floor else 0):
                person(low + along * dice.uniform(1, wide - 1) + out * 0.95 + UP * 0.1)
    roof = at + UP * 12.4
    sheet("roof", roof + (-7.2, 0.1, 6.2), roof + (7.2, 0.1, 6.2), roof + (7.2, 0.1, -6.2), roof + (-7.2, 0.1, -6.2), 0.9)
    for along, size, moves in ((X, (14.6, 0.5, 0.25), ((0, 0.25, 6.2), (0, 0.25, -6.2))), (Z, (0.25, 0.5, 12.6), ((7.2, 0.25, 0), (-7.2, 0.25, 0)))):
        for move in moves:
            box("metal", size, roof + move, teal, cell=1.2)
    roof_clutter(roof + UP * 0.1, 13, 11, 9)
    # Outside stairs at the corner of the yard.
    for floor in range(3):
        a = at + (-8.2, 3.1 * floor, 9.2 if floor % 2 else 6.4)
        c = at + (-8.2, 3.1 * (floor + 1), 6.4 if floor % 2 else 9.2)
        for x in (0, 1.1):
            rod("metal", a + X * x, c + X * x, 0.1, teal)
            rod("metal", a + X * x + UP, c + X * x + UP, 0.05, teal)
        for i in range(11):
            box("metal", (1.1, 0.05, 0.28), a + (c - a) * i / 11 + X * 0.55, (0.4, 0.4, 0.4), cell=9)


def strip():
    """The yard in front of the motel: parking, food carts and people eating."""
    y = p.GROUND + 0.02
    sheet("paving", (22.8, y, 38.6), (38.6, y, 38.6), (38.6, y, 23), (22.8, y, 23), 0.8, (0.42, 0.42, 0.43))
    colors = [(0.6, 0.16, 0.1), (0.2, 0.36, 0.36), (0.65, 0.45, 0.12)]
    for i, (x, z) in enumerate(((26.4, 33.2), (30.4, 33.2), (34.4, 33.2))):
        p.cart((x, y, z), colors[i])
    for x, z in ((25.8, 37.6), (29.8, 37.4), (33.4, 37.7)):
        p.table((x, y, z))
        person(np.array([x + 0.9, y, z + 0.2]))
    for i in range(3):
        z = 32.4 + i * 2.4
        p.string_lights((22.6, 5, z), (38.4, 4.7, z + 0.6), 0.9, count=16)
    for z in (32.4, 37.4):
        rod("metal", (38.4, y, z), (38.4, 4.9, z), 0.1, (0.4, 0.4, 0.4))
    tints = [(0.5, 0.42, 0.22), (0.25, 0.32, 0.36), (0.42, 0.18, 0.13), (0.55, 0.54, 0.5)]
    for i, x in enumerate((24.6, 28.6, 31.4, 36.6)):
        car(np.array([x, y, 26.8]), False, -1 if i % 2 else 1, tints[i], i == 3)
    dumpster(np.array([23.9, y, 30.6]), 1.57)
    rubbish(np.array([24.2, y, 32.2]), 6)
    # A sign on a pole for people driving past.
    rod("metal", (37.6, y, 37.6), (37.6, 9.5, 37.6), 0.35, (0.4, 0.4, 0.4), 8)
    p.wide_ad((37.9, 8.2, 37.6), 4.8, 2, False)


def build():
    streets()
    panels(p.LEFT, 14, 14, 6, FADED)
    panels(p.BACK, 11.2, 14, 8, [FADED[2], FADED[1], FADED[2], FADED[0]])
    motel()
    strip()
    dishes(p.LEFT + UP * 22.5, 12, 12, 7)
    dishes(p.BACK + UP * 28.5, 9, 12, 5)
    roof_clutter(p.LEFT + UP * 22.5, 14, 14, 12)
    roof_clutter(p.BACK + UP * 28.5, 11.2, 14, 8)
    p.billboard((15.5, 34.4, 15), 10, 0, False, 3.4)
    p.tall_ad((23.05, 13.5, 28), 3.1, 16, 1, False, 0.2)
    p.tall_ad((11.3, 13.6, 39.05), 3.0, 15, 3, True, 0.4)
    p.tall_ad((21.65, 17, 13), 2.6, 13, 0, False, 0.6)
    p.neon("ROOMS", (38.7, 9.4, 21.4), True, (1.0, 0.12, 0.2), 1.5)
    p.neon("GRISTWELL", (22.9, 13.6, 37.4), True, (1.0, 0.45, 0.08), 1.25)
    p.neon("SOFTGLOVE", (21.3, 17.5, 21.9), True, (0.2, 0.45, 1.0), 1.0)
    for spot, out in (((39, 0.17, 27), X), ((39, 0.17, 10), X), ((9.5, 0.17, 39), Z), ((25.5, 0.17, 39), Z)):
        lamp(np.array(spot), np.array(out))
    ends = [pole(np.array(q)) for q in ((38.6, 0.17, -14), (38.6, 0.17, 16.5), (38.4, 0, 60))]
    for a, c in zip(ends, ends[1:]):
        for s, t in zip(a, c):
            cable(s, t, 1.2, 0.05, 14)
    for goal in ((22.2, 15, 34), (30, 12.6, 21.2), (21, 20, 20)):
        cable(ends[1][1], goal, 1.0, 0.045, 10)
    p.traffic([
        (12, 41.6, "+x", (0.45, 0.4, 0.3)), (18, 41.6, "+x", (0.2, 0.3, 0.32)), (30, 44.3, "+x", (0.5, 0.2, 0.14)),
        (21, 49.6, "-x", (0.6, 0.58, 0.5), "van"), (41.6, 13, "+z", (0.4, 0.42, 0.42)), (41.6, 19, "+z", (0.55, 0.45, 0.2)),
        (44.3, 31, "+z", (0.22, 0.24, 0.26)), (49.4, 15, "-z", (0.36, 0.14, 0.1)),
    ])  # fmt: skip
    p.crowd(28, UMBRELLAS)
    for spot in ((8, 38.8), (20.6, 38.9), (38.9, 12.5)):
        rubbish(np.array([spot[0], 0.17, spot[1]]), dice.randint(3, 5))


if __name__ == "__main__":
    p.run("low_middle", build, {}, 41)
