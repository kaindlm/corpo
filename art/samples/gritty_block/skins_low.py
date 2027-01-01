"""The other looks of the Low level: a tenement yard, flats under a flyover, an arcade street, a capsule hotel."""

import math

import block as b
import lot
import parts as p
from block import COLD, SODIUM, TUBE, UP, WARM, X, Z, box, cable, car, dice, fire_escape, lathe, look, pane, rod, roof_clutter, shops, tank
from lot import v
from skins import CARS, Y, building, floor, line, people, skin
from skins_low_middle import washing

RUST, IRON = (0.55, 0.36, 0.27), (0.4, 0.32, 0.28)
PINK, AMBER, GREEN, BLUE = (1.0, 0.12, 0.45), (1.0, 0.5, 0.06), (0.15, 1.0, 0.4), (0.2, 0.5, 1.0)


def lights(color, power):
    return tuple(k * power for k in color)


def cables(count, low=6, high=18):
    for _ in range(count):
        a = (dice.uniform(9, 21), dice.uniform(low, high), dice.uniform(18, 22))
        c = (dice.uniform(22, 37), dice.uniform(low, high * 0.8), dice.uniform(17, 24))
        cable(a, c, dice.uniform(0.5, 1.6), 0.045, 9)


@skin("low")
def tenement_yard():
    """Brick tenements packed around a yard that never sees the sun."""
    tints = [(1.0, 1.0, 1.0), (1.15, 0.9, 0.8), (0.85, 0.85, 0.9), (1.0, 0.85, 0.75)]
    plots = [((13.4, 0, 12.6), 12.6, 11.4, 7), ((29.4, 0, 11.6), 17.6, 9.4, 5), ((11.6, 0, 28.6), 9.2, 19, 5)]
    for i, (at, wide, deep, floors) in enumerate(plots):
        roof = building(at, wide, deep, floors, look(tint=tints[i], lit=0.52, bay=2.4), extras=True)
        roof_clutter(roof, wide, deep, 12)
        for corner, along, out, long in lot.faces(wide, deep, v(*at) + UP * 4.5):
            for start in ([1.0, long - 5.2] if long > 14 else [long / 2 - 1.8]):
                fire_escape(corner + along * start, along, out, floors)
    tank(v(13, 28.9, 12))
    # A fourth, lower house that closes the yard on one side.
    roof = building((33.2, 0, 28.4), 9.6, 8.6, 2, look(mat="plaster", tint=(0.72, 0.7, 0.56), boarded=0.12), extras=True)
    roof_clutter(roof, 9.6, 8.6, 7)
    floor("paving", 16.4, 16.6, 38.6, 38.6, Y + 0.02, 0.9, (0.6, 0.58, 0.55))
    for y in (7.5, 10.4, 13.6, 16.4):
        for k in range(2):
            z = 18.6 + k * 4.4 + dice.uniform(-0.6, 0.6)
            washing((16.6, y + 1.2, z + 2), (27.6 + k * 1.2, y, 16.6 + k * 0.3), 9)
    for x, z in ((20, 21), (22, 30), (24.6, 35)):
        lathe("metal", [(0.32, 0), (0.34, 0.4), (0.32, 0.86), (0.28, 0.7)], v(x, Y, z), 12, RUST)
        for _ in range(7):
            foot = v(x + dice.uniform(-0.15, 0.15), 0.9, z + dice.uniform(-0.15, 0.15))
            rod("light", foot, foot + v(dice.uniform(-0.1, 0.1), dice.uniform(0.3, 0.7), 0), 0.13, (1, 0.45, 0.1), glow=lights((1.0, 0.42, 0.1), 70))
        lot.halo((x, 1.6, z), 9, 7, (1.0, 0.45, 0.12), 0.12)
        people(5, x - 1.6, z - 1.6, x + 1.6, z + 1.6)
    for x, z, turn in ((18, 34, 1.57), (18, 26, 1.57), (27, 18.2, 0)):
        b.dumpster(v(x, Y, z), turn)
        b.rubbish(v(x + 1.4, Y, z + 0.6), 8)
    car(v(27.4, Y, 28.4), False, 1, (0.4, 0.26, 0.2))
    car(v(21.4, Y, 25.6), True, 1, (0.33, 0.34, 0.33), True)
    p.cart((29, Y, 36.4), (0.6, 0.16, 0.1))
    p.cart((34.4, Y, 36.6), (0.2, 0.36, 0.36))
    p.string_lights((16.6, 5.4, 36), (38, 5, 36.8), 1.2, count=20)
    p.string_lights((16.6, 5.4, 32), (28, 5, 33), 0.9, count=12)
    people(18, 19, 32, 37.6, 38.4)
    cables(9)
    p.tall_ad((16.45, 12, 27), 2.6, 12, 1, False, 0.2)
    p.tall_ad((11.6, 12, 38.35), 2.6, 12, 2, True, 0.5)
    p.billboard((30, 24.4, 11.4), 11, 1, True, 2.4)
    p.neon("ROOMS", (38.5, 13, 16.3), True, (1.0, 0.12, 0.2), 1.3, dead=0.15)
    p.neon("LAGOON", (16.6, 14, 38.3), True, (0.1, 0.8, 1.0), 1.1)


@skin("low")
def overpass_flats():
    """A flyover runs straight over the block. The flats came later."""
    roof = building((14, 0, 12.6), 13.6, 11, 7, look(mat="concrete", tint=(0.9, 0.9, 0.86), opening=(0.6, 1.6)), extras=True)
    roof_clutter(roof, 13.6, 11, 11)
    fire_escape(v(9, 4.5, 18.1), X, Z, 7)
    roof = building((31, 0, 12), 15, 9.8, 5, look(tint=(1.0, 0.88, 0.8)), extras=True)
    roof_clutter(roof, 15, 9.8, 10)
    fire_escape(v(33, 4.5, 16.9), X, Z, 5)
    # The road deck, its pillars, lamps and traffic.
    y, z0, z1 = 9.0, 21.2, 30.6
    middle = (z0 + z1) / 2
    box("concrete", (58.8, 1.3, z1 - z0), (23, y - 0.65, middle), (0.75, 0.74, 0.7), cell=2)
    floor("asphalt", -6.4, z0 + 0.4, 52.4, z1 - 0.4, y + 0.02, 1.3)
    for z in (z0 + 0.2, z1 - 0.2):
        box("concrete", (58.8, 1.1, 0.35), (23, y + 0.5, z), (0.85, 0.83, 0.78), cell=1.2)
    for x in range(-5, 52, 3):
        box("light", (1.5, 0.02, 0.14), (x, y + 0.04, middle), (0.75, 0.72, 0.6))
    for x in (-4, 11, 23, 35, 50):
        box("concrete", (2.0, y - 1.3, 2.0), (x, (y - 1.3) / 2, middle), (0.7, 0.69, 0.65), cell=1.2)
        box("concrete", (2.4, 1.1, z1 - z0 - 1), (x, y - 1.8, middle), (0.7, 0.69, 0.65), cell=1.2)
    for x in (4, 17, 30, 43):
        at = v(x, y, z0 + 0.3)
        rod("metal", at, at + UP * 5.4, 0.14, (0.42, 0.4, 0.38), 6)
        rod("metal", at + UP * 5.4, at + UP * 5.6 + Z * 2, 0.09, (0.42, 0.4, 0.38))
        box("light", (0.25, 0.06, 0.6), at + UP * 5.5 + Z * 1.9, SODIUM, glow=lights(SODIUM, 60))
        lot.halo(at + UP * 5 + Z * 2, 9, 8, SODIUM, 0.05)
    for i, x in enumerate((2, 9.5, 16, 24.5, 31, 39)):
        car(v(x, y, middle + 2.2), True, 1, CARS["low"][i % 5], i == 3)
        car(v(x + 3, y, middle - 2.2), True, -1, CARS["low"][(i + 2) % 5], i == 1)
    # Life underneath: shops against the pillars, beds, bikes and a noodle bar.
    floor("paving", 7, 18, 38.6, 38.6, Y + 0.02, 0.9, (0.6, 0.58, 0.55))
    for x, tint in ((14.4, (0.5, 0.32, 0.25)), (18.4, (0.35, 0.42, 0.42)), (27, (0.55, 0.5, 0.35)), (31.2, (0.3, 0.36, 0.45))):
        box("corrugated", (3.6, 3, 4.6), (x, 1.7, 26.4), tint, cell=0.9)
        pane(v(x - 1.5, 0.7, 28.74), X, 3.0, 1.9, True, dice.choice([WARM, TUBE, COLD]), Z, 0.99)
        b.awning(v(x, 3.1, 28.8), X, Z, 3.6)
        people(3, x - 1.4, 29.6, x + 1.4, 31)
    for x in (16.6, 20.4, 29, 33):
        box("light", (1.4, 0.08, 0.14), (x, 7.4, 28.6), TUBE, glow=lights(TUBE, 34))
    p.neon("NOODLES", (13, 8.5, 30.8), True, PINK, 1.5, False)
    p.neon("PARTS", (16.4, 4.4, 28.9), True, AMBER, 1.0, False)
    for x, color in ((11, (0.6, 0.16, 0.1)), (20, (0.65, 0.45, 0.12)), (30, (0.2, 0.36, 0.36))):
        p.cart((x, Y, 34.6), color)
    for x, z in ((36, 33), (36.2, 36.4)):
        car(v(x, Y, z), True, 1, dice.choice(CARS["low"]))
    for z in (32.6, 37):
        p.string_lights((8, 5, z), (38, 4.8, z + 0.4), 1.3, count=26)
    b.dumpster(v(8.6, Y, 24), 1.57)
    b.rubbish(v(9.4, Y, 27), 9)
    people(22, 8, 32, 37.6, 38.4)
    p.billboard((26, 16.4, 20.2), 13, 0, True, 4)
    p.tall_ad((20.95, 17, 12.6), 2.6, 13, 0, False, 0.2)
    p.tall_ad((38.65, 11, 12), 2.8, 11, 3, False, 0.6)
    p.wide_ad((22, 8.4, 30.75), 4.4, 2, True)


@skin("low")
def arcade_street():
    """Arcades, pawn shops and lenders, all open all night."""
    fronts = [
        ((11.4, 0, 12), 9.2, 10.4, 5, (0.85, 0.8, 0.75)), ((21.6, 0, 11.4), 9.6, 9.2, 4, (0.6, 0.62, 0.72)), ((32.6, 0, 12), 11, 10.4, 3, (0.95, 0.7, 0.6)),
        ((11.2, 0, 23), 8.8, 9.6, 3, (0.7, 0.75, 0.62)), ((11.4, 0, 33.4), 9.2, 9.8, 4, (0.9, 0.62, 0.55)),
    ]  # fmt: skip
    for i, (at, wide, deep, floors, tint) in enumerate(fronts):
        roof = building(at, wide, deep, floors - 1, look(mat="plaster" if i % 2 else "brick", tint=tint, lit=0.6, bay=2.3, lamps=(3, 3, 3, 3)), extras=True)
        roof_clutter(roof, wide, deep, 6)
        color = (PINK, BLUE, AMBER, GREEN, PINK)[i]
        for corner, along, out, long in lot.faces(wide + 0.4, deep + 0.4, at):
            # Tubes outline every building, and a strip of moving bulbs runs over the shops.
            for y in (4.5, 4.5 + 3 * (floors - 1) + 0.9):
                line(corner + UP * y + out * 0.25, corner + along * long + UP * y + out * 0.25, color, 14, 0.12)
            line(corner + UP * 4.5 + out * 0.2, corner + UP * (4.5 + 3 * (floors - 1)) + out * 0.2, color, 10, 0.1)
            for k in range(round(long / 0.6)):
                bulb = corner + along * (0.3 + 0.6 * k) + out * 0.5 + UP * 4.1
                rod("light", bulb, bulb + UP * 0.12, 0.13, WARM, 5, glow=lights(WARM, 24))
        lot.halo(v(at[0] + wide / 2, 6, at[2] + deep / 2), 16, 12, color, 0.045)
    p.neon("ARCADE", (32.6, 9.4, 17.6), True, PINK, 2.4, False)
    p.neon("PAWN", (22, 9.6, 16.5), True, AMBER, 2.0, False)
    p.neon("LOANS", (15.9, 9, 24), False, GREEN, 1.9, False)
    p.neon("LUCKY", (16.5, 9.6, 33.4), False, PINK, 2.0, False)
    p.neon("BAR", (38.7, 9, 17), True, BLUE, 1.6)
    p.neon("OPEN", (16.4, 14.6, 38.2), True, (1.0, 0.2, 0.15), 1.4)
    # The covered lane in the middle, lit from above, with machines down both sides.
    floor("paving", 16.6, 17.4, 38.6, 38.6, Y + 0.02, 0.9, (0.7, 0.66, 0.66))
    for i in range(7):
        x = 20 + 2.9 * i
        for z in (22.6, 28.6):
            rod("metal", (x, Y, z), (x, 4.6, z), 0.13, IRON)
        for k in range(6):
            s, t = math.pi * k / 6, math.pi * (k + 1) / 6
            a, c = (v(x, 4.6 + 1.5 * math.sin(q), 25.6 - 3 * math.cos(q)) for q in (s, t))
            rod("light", a, c, 0.1, (PINK, BLUE)[i % 2], 5, glow=lights((PINK, BLUE)[i % 2], 11))
    for i in range(12):
        x = 20.8 + 1.45 * i
        for z, face in ((22.4, Z), (28.8, Z)):
            color = dice.choice([PINK, BLUE, AMBER, GREEN])
            box("metal", (0.95, 1.9, 0.8), (x, 1.1, z), tuple(0.15 + 0.3 * k for k in color), cell=2)
            box("light", (0.7, 0.6, 0.05), (x, 1.45, z + 0.42), color, glow=lights(color, 7))
            box("light", (0.85, 0.2, 0.05), (x, 1.95, z + 0.42), color, glow=lights(color, 9))
            if dice.random() < 0.6:
                people(1, x - 0.2, z + 1.0, x + 0.2, z + 1.3, umbrellas=[None])
    lot.halo((29, 3, 26), 26, 12, PINK, 0.05)
    people(16, 20, 24, 37, 27.6, umbrellas=[None])
    people(20, 19, 31, 37.6, 38.4)
    for x, color in ((21.4, (0.6, 0.16, 0.1)), (27.4, (0.2, 0.36, 0.36)), (33.6, (0.65, 0.45, 0.12))):
        p.cart((x, Y, 34.4), color)
    p.tall_ad((26.55, 12, 11.4), 2.4, 9, 2, False, 0.2)
    p.wide_ad((38.3, 13, 11.6), 6.6, 2, False)
    p.billboard((11.4, 25.6, 12), 8, 0, False, 2.4)
    p.billboard((11.4, 21.8, 33), 8, 3, False, 2.6)
    cables(8, 6, 13)


def capsule_window(face, along, out, lit, color):
    """A wide window in a dark frame. The shader draws the room, its curtains and its television."""
    wide, high, dark = 1.5, 1.15, (0.12, 0.11, 0.11)
    pane(face - along * wide / 2 - UP * high / 2, along, wide, high, lit, color, out)
    for s in (-1, 1):
        box("metal", abs(along) * 0.09 + abs(out) * 0.14 + UP * (high + 0.18), face + along * s * (wide / 2 + 0.04), dark)
        box("metal", abs(along) * wide + abs(out) * 0.14 + UP * 0.09, face + UP * s * (high / 2 + 0.04), dark)


def capsules(at, wide, deep, rows, y=5.2):
    """A tower of rooms the size of a bed, each with one window to look into."""
    at = v(*at)
    box("concrete", (wide - 1.4, rows * 2.2 + 1, deep - 1.4), at + UP * (y + rows * 1.1), (0.4, 0.4, 0.4), cell=2)
    pale = [(0.9, 0.88, 0.8), (0.8, 0.78, 0.7), (0.7, 0.72, 0.7), (0.85, 0.72, 0.58)]
    for corner, along, out, long in lot.faces(wide - 1.4, deep - 1.4, at + UP * y):
        count = int(long / 2.35)
        step = long / count
        for row in range(rows):
            for i in range(count):
                if dice.random() < 0.05:
                    continue
                push = dice.choice([1.0, 1.0, 1.35])
                tint = tuple(k * dice.uniform(0.75, 1.05) for k in dice.choice(pale))
                middle = corner + along * step * (i + 0.5) + UP * (2.2 * row + 1.1)
                box("metal", abs(along) * (step - 0.22) + abs(out) * push + UP * 1.95, middle + out * push / 2, tint, cell=1)
                color = dice.choice([WARM, WARM, WARM, SODIUM, TUBE, COLD])
                capsule_window(middle + out * (push + 0.03), along, out, dice.random() < 0.6, color)
                if dice.random() < 0.13:
                    b.lantern(middle + out * (push + 0.24) + along * 0.86 + UP * 0.8, dice.choice(b.LANTERNS), 0.26)
                if dice.random() < 0.2:
                    b.cooler(middle + out * push - UP * 0.9 + along * 0.6, along, out)
        b.pipes(corner + out * 1.0, along, out, long, rows * 2.2)
    return at + UP * (y + rows * 2.2 + 1)


@skin("low")
def capsule_hotel():
    """A capsule hotel. The top floor has windows that open, for a fee."""
    for (x, z), wide, deep, rows in (((14, 14), 13.4, 13, 11), ((13, 31), 11, 11.6, 6), ((31.4, 12.8), 12.4, 10.4, 7)):
        p.ground_floor(v(x, 0, z), wide, deep, shops)
        roof = capsules((x, 0, z), wide, deep, rows)
        floor("roof", x - wide / 2 + 0.7, z - deep / 2 + 0.7, x + wide / 2 - 0.7, z + deep / 2 - 0.7, roof[1] + 0.02, 0.8)
        roof_clutter(roof, wide - 1.4, deep - 1.4, 9)
        fire_escape(v(x + wide / 2 - 5, 4.6, z + deep / 2 + 0.6), X, Z, max(2, round(rows * 0.7)))
    tank(v(12, 33.6, 12))
    floor("paving", 19.6, 19.6, 38.6, 38.6, Y + 0.02, 0.9, (0.62, 0.6, 0.58))
    # Rows of noodle bars with stools, and lockers for people who cannot afford a capsule.
    for z in (24.4, 31.2):
        box("metal", (13, 1.0, 1.4), (30, 0.7, z), (0.5, 0.3, 0.2), cell=0.9)
        box("metal", (13.6, 0.14, 3.6), (30, 3.3, z + 0.3), (0.45, 0.18, 0.14), cell=1)
        line((23.4, 3.1, z + 1.8), (36.6, 3.1, z + 1.8), WARM, 40, 0.1)
        for x in (23.6, 30, 36.4):
            rod("metal", (x, Y, z - 0.9), (x, 3.3, z - 0.9), 0.12, IRON)
        for i in range(12):
            x = 24 + 1.08 * i
            lathe("metal", [(0.05, 0), (0.05, 0.6), (0.2, 0.62), (0, 0.66)], v(x, Y, z + 1.4), 8, (0.5, 0.3, 0.2))
            if dice.random() < 0.75:
                people(1, x, z + 1.75, x + 0.05, z + 1.8, umbrellas=[None])
            if i % 3 == 0:
                lantern = v(x, 2.8, z + 2.0)
                lot.globe("light", lantern + UP * 0.28, 0.26, (1, 0.25, 0.1), lights((1.0, 0.22, 0.08), 12), 8)
        for x in (26, 30, 34):
            b.person(v(x, Y, z - 1.2))
        lot.halo((30, 2.4, z + 1.6), 22, 9, WARM, 0.06)
    for i in range(9):
        box("metal", (0.9, 2.1, 0.7), (21.4, 1.2, 21.4 + i * 0.95), (0.3, 0.42, 0.42) if i % 3 else (0.5, 0.3, 0.2), cell=2)
        box("light", (0.05, 0.08, 0.3), (21.78, 1.9, 21.4 + i * 0.95), (0.2, 1, 0.3) if i % 2 else (1, 0.15, 0.1), glow=(3, 3, 1))
    p.string_lights((19, 6, 36.4), (38.4, 5, 36.8), 1.2, count=20)
    p.cart((25, Y, 36.4), (0.2, 0.36, 0.36))
    p.cart((33, Y, 36.6), (0.6, 0.16, 0.1))
    people(18, 21, 27, 37.6, 38.4)
    p.neon("CAPSULE", (21.6, 18, 20.6), True, BLUE, 1.9)
    p.neon("BEDS", (19.3, 13, 37.4), True, PINK, 1.6)
    p.neon("SOFTGLOVE", (31, 17.4, 19.4), True, (0.3, 0.55, 1.0), 1.2, False)
    p.billboard((13.2, 25.8, 31), 8, 1, False, 3.2)
    p.tall_ad((8.8, 13, 38.3), 2.4, 10, 0, True, 0.2)
    p.wide_ad((38.7, 12.6, 12.6), 6, 3, False)
    cables(9, 6, 16)
