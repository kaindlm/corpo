"""The other looks of the Low-middle level: panel blocks, walk-ups, flats on a garage and a bus depot."""

import block as b
import high as u
import lot
import low_middle as first
import parts as p
from block import COLD, TUBE, UP, WARM, X, Z, box, cable, car, dice, look, rod, roof_clutter, sheet, tower
from lot import v
from middle import bus
from skins import CARS, Y, building, fence, floor, line, people, skin

GREY, TEAL = (0.42, 0.42, 0.42), (0.35, 0.62, 0.6)
FADED = first.FADED


def washing(a, c, count=7):
    points = cable(a, c, 0.5, 0.03, count + 1)
    for q in points[1:-1]:
        tint = dice.choice([(0.7, 0.68, 0.6), (0.3, 0.4, 0.5), (0.55, 0.2, 0.15), (0.4, 0.42, 0.3), (0.75, 0.6, 0.2)])
        side = v(c[0] - a[0], 0, c[2] - a[2])
        side = side / max(abs(side).max(), 1e-6) * 0.3
        drop = UP * dice.uniform(0.6, 1.0)
        for order in (1, -1):
            b.quad("cloth", *[q - side - drop, q + side - drop, q + side, q - side][::order], tint)


@skin("low_middle")
def panel_blocks():
    """Two long slabs of concrete panels with a row of garages and a worn playground between them."""
    first.panels(v(23, 0, 11.8), 30.8, 9.4, 7, [FADED[2], FADED[1], FADED[2]])
    first.panels(v(11.8, 0, 30), 9.4, 16.6, 4, [FADED[0], FADED[3]])
    roof_clutter(v(23, 25.5, 11.8), 30.8, 9.4, 13)
    roof_clutter(v(11.8, 16.5, 30), 9.4, 16.6, 9)
    first.dishes(v(23, 25.5, 11.8), 28, 8, 8)
    first.dishes(v(11.8, 16.5, 30), 8, 14, 5)
    floor("paving", 17, 17.4, 38.6, 38.6, Y + 0.02, 0.8, (0.45, 0.45, 0.46))
    # Garages, one of them open and in use.
    at = v(30.6, 0, 20.6)
    box("concrete", (15.4, 2.7, 4.6), at + UP * 1.5, (0.8, 0.78, 0.72), cell=1)
    box("roof", (15.8, 0.16, 5.2), at + UP * 2.95, (1.2, 1.2, 1.2), cell=1)
    for i in range(6):
        spot = at + v(-6.4 + 2.56 * i, 1.3, 2.32)
        if i == 3:
            box("light", (2.2, 2.2, 0.05), spot, (0.9, 0.8, 0.5), glow=(3.4, 2.6, 1.5))
            continue
        box("corrugated", (2.25, 2.3, 0.1), spot, dice.choice([TEAL, (0.6, 0.3, 0.2), (0.5, 0.5, 0.46), (0.3, 0.36, 0.45)]), cell=0.8)
    car(v(31.7, Y, 25.4), False, 1, (0.5, 0.2, 0.14))
    people(4, 29.6, 23.8, 33.6, 27, umbrellas=[None])
    for spot, out in (((27, Y, 29), Z), ((33.4, Y, 32), X), ((20.4, Y, 30), X)):
        b.lamp(v(*spot), out)
    # The playground.
    floor("paving", 21, 29.6, 32, 37.8, Y + 0.05, 0.9, (0.75, 0.6, 0.4))
    for x in (22.6, 26.2):
        for s in (-0.8, 0.8):
            rod("metal", (x, Y, 32 + s), (x, 2.6, 32), 0.1, (0.7, 0.25, 0.12))
    rod("metal", (22.6, 2.6, 32), (26.2, 2.6, 32), 0.1, (0.7, 0.25, 0.12))
    for x in (23.6, 25.2):
        for s in (-0.25, 0.25):
            rod("metal", (x + s, 0.7, 32), (x + s, 2.6, 32), 0.03)
        box("metal", (0.6, 0.06, 0.3), (x, 0.7, 32), (0.2, 0.4, 0.5))
    for i in range(4):
        lot.ring((29.4, Y, 33.6), 2.2 - i * 0.45, TEAL, UP, 14, width=0.07, mat="metal")
        for k in range(3):
            lot.ring((29.4, Y, 33.6), 2.0, TEAL, (1, 0, 0.6 * k), 16, width=0.07, share=1.0, mat="metal")
    fence((20.8, Y, 38), (32.4, Y, 38), 1.0, TEAL, 0.5)
    people(10, 21, 30, 32, 37.6)
    for x, z in ((35.4, 30), (35.6, 33.4), (35.2, 36.6), (18.4, 25)):
        car(v(x, Y, z), True, 1, dice.choice(CARS["low_middle"]))
    for z in (28.6, 38.2):
        rod("metal", (19, Y, z), (19, 3.0, z), 0.09, GREY)
    washing((19, 2.9, 28.6), (19, 2.9, 38.2), 11)
    b.dumpster(v(37.6, Y, 27.6), 1.57)
    b.rubbish(v(37, Y, 26), 8)
    p.tall_ad((38.75, 15.5, 11.8), 3.6, 17, 3, False, 0.3)
    p.billboard((25, 30.4, 12), 12, 1, True, 2.2)
    p.tall_ad((11.8, 11.5, 38.75), 2.8, 11, 0, True, 0.6)
    p.neon("BETTERKIN", (17, 13, 37.2), True, (1.0, 0.15, 0.4), 1.0)


@skin("low_middle")
def walk_ups():
    """Four-floor walk-ups over shops, with outside stairs and lives lived on the roof."""
    plots = [
        ((11.6, 0, 11.6), 9, 9, 5), ((21.4, 0, 11), 9.4, 8, 4), ((31.8, 0, 11.6), 10, 9, 3),
        ((11.2, 0, 21.8), 8.4, 9.6, 4), ((11.6, 0, 32.6), 9, 10.4, 3),
    ]  # fmt: skip
    for i, (at, wide, deep, floors) in enumerate(plots):
        tint = FADED[i % 4]
        style = look(
            mat=("plaster", "brick", "plaster", "plaster", "brick")[i], tint=tint if i not in (1, 4) else (1.1, 0.95, 0.9), bay=2.4,
            opening=(0.55, 1.6), lit=0.55, boarded=0.04, shuttered=0.12, lamps=(5, 2, 4, 3), frame=(0.6, 0.58, 0.52),
        )  # fmt: skip
        roof = building(at, wide, deep, floors, style)
        for corner, along, out, long in lot.faces(wide, deep, v(*at) + UP * 4.5):
            if along is X:
                b.fire_escape(corner + along * (long - 4.2), along, out, floors)
        roof_clutter(roof, wide, deep, 4)
        first.dishes(roof, wide, deep, 3)
        for z in (-0.3, 0.32):
            for x in (-0.36, 0.36):
                rod("metal", roof + v(x * wide, 0, z * deep), roof + v(x * wide, 2.4, z * deep), 0.08, GREY)
            washing(roof + v(-0.36 * wide, 2.3, z * deep), roof + v(0.36 * wide, 2.3, z * deep), 6)
        people(3, roof[0] - 3, roof[2] - 2, roof[0] + 3, roof[2] + 3, roof[1] + 0.05, [None])
    # A roof party on the corner.
    for z in (29, 31.6, 34.2):
        p.string_lights((8, 16.6, z), (15.4, 16.4, z + 0.6), 0.5, count=11)
    # The yard: a street market of vans and tables.
    floor("paving", 17, 17, 38.6, 38.6, Y + 0.02, 0.9, (0.6, 0.6, 0.6))
    for x, z, tint in ((21.4, 24, (0.55, 0.5, 0.4)), (28.6, 23.6, (0.25, 0.4, 0.42)), (35.4, 24, (0.6, 0.25, 0.16))):
        car(v(x, Y, z), True, 1, tint, True)
        b.drape(v(x - 2.3, 2.8, z + 1), X * 4.4, Z * 2.2 - UP * 0.5, tuple(k * 1.4 for k in tint), 0.1)
        box("light", (3.4, 0.08, 0.1), (x, 2.35, z + 1.3), WARM, glow=tuple(k * 40 for k in WARM))
        box("metal", (3.8, 0.8, 0.8), (x, 0.6, z + 2.6), (0.5, 0.42, 0.32), cell=0.8)
        for _ in range(9):
            box("cloth", (0.35, 0.22, 0.3), (x + dice.uniform(-1.7, 1.7), 1.1, z + 2.6), dice.choice([(0.8, 0.35, 0.1), (0.35, 0.5, 0.15), (0.7, 0.6, 0.25)]))
        people(6, x - 2, z + 3.4, x + 2, z + 5)
    p.cart((23, Y, 34.6), (0.6, 0.16, 0.1))
    p.cart((29, Y, 35), (0.2, 0.36, 0.36))
    p.cart((35, Y, 34.4), (0.65, 0.45, 0.12))
    for z in (29, 32, 36.6):
        p.string_lights((16.2, 6, z), (38.4, 5.2, z + 0.8), 1.1, count=20)
    for z in (29.8, 37.4):
        rod("metal", (38.4, Y, z), (38.4, 5.4, z), 0.1, GREY)
    people(16, 19, 29, 37.6, 38.4)
    p.tall_ad((16.35, 12, 32.4), 2.6, 9, 1, False, 0.2)
    p.wide_ad((21.4, 13, 15.35), 6.4, 0, True)
    p.wide_ad((37.05, 9, 11.6), 6, 3, False)
    p.billboard((11.6, 23.4, 12), 7, 2, False, 2)
    p.neon("NOODLES", (16.4, 11.6, 26.4), True, (1.0, 0.3, 0.1), 1.05)
    p.neon("HAIR", (26.4, 12, 15.4), True, (0.3, 0.9, 1.0), 1.1)


@skin("low_middle")
def garage_flats():
    """Flats built on top of a parking garage, because the ground was already taken."""
    at = v(17.6, 0, 17.4)
    wide, deep = 21.6, 21.4
    for level in range(4):
        y = 0.3 + 3.1 * level
        floor("concrete", 7, 6.8, 28.2, 28, y + 0.15, 1.2, (0.7, 0.7, 0.68))
        for corner, along, out, long in lot.faces(wide, deep, at + UP * y):
            box("concrete", abs(along) * long + abs(out) * 0.3 + UP * 1.15, corner + along * long / 2 + UP * 0.3, (0.75, 0.74, 0.7), cell=1)
            for i in range(6):
                box("concrete", (0.6, 3.1, 0.6), corner + along * (long / 5) * i + UP * 1.4 - out * 0.3, (0.65, 0.64, 0.6), cell=1.2)
            for i in range(4):
                spot = corner + along * long * (i + 0.5) / 4 - out * 1.6 + UP * 2.65
                box("light", abs(along) * 1.5 + abs(out) * 0.12 + UP * 0.07, spot, TUBE, glow=tuple(k * 22 for k in TUBE))
            for i in range(7):
                if dice.random() < 0.72:
                    car(corner + along * (2 + 2.75 * i) - out * 3.2 + UP * 0.2, along is Z or along[2] < 0, dice.choice([-1, 1]), dice.choice(CARS["low_middle"]))
    box("concrete", (9, 12, 9), (12, 6.3, 12), (0.4, 0.4, 0.4), cell=3)
    top = at + UP * 12.7
    floor("roof", 6.8, 6.7, 28.4, 28.1, 12.72, 1.0, (1.3, 1.3, 1.3))
    for corner, along, out, long in lot.faces(wide, deep, top):
        box("concrete", abs(along) * long + abs(out) * 0.3 + UP * 1.0, corner + along * long / 2 + UP * 0.4, (0.75, 0.74, 0.7), cell=1)
    for (x, z), w, d, floors, tint in (((13, 12.6), 11.2, 11.2, 5, FADED[1]), ((12.4, 24), 8.4, 7.6, 3, FADED[0]), ((24.4, 11.6), 7.4, 8.4, 3, FADED[3])):
        spot = v(x, 12.7, z)
        style = look(mat="plaster", tint=tint, bay=2.8, opening=(0.6, 1.5), lit=0.6, boarded=0.03, frame=(0.7, 0.7, 0.66), lamps=(4, 3, 4, 3))
        tower(spot, (w, d), floors, style)
        roof_clutter(spot + UP * 3 * floors, w, d, 7)
        first.dishes(spot + UP * 3 * floors, w, d, 3)
    # Plants, tables and washing on the garage roof.
    for x, z in ((20.4, 26.6), (24, 20), (27, 25)):
        box("concrete", (2.2, 0.6, 1.0), (x, 13, z), (0.6, 0.5, 0.4), cell=1)
        u.hedge((x - 1, 13.3, z), (x + 1, 13.3, z), 0.6, 0.7)
    for x in (19, 27.6):
        rod("metal", (x, 12.7, 22.6), (x, 15.2, 22.6), 0.08, GREY)
    washing((19, 15.1, 22.6), (27.6, 15.1, 22.6), 11)
    people(8, 18, 18, 27, 27, 12.75, [None])
    # The ramp, the pay booth and a tire shop.
    floor("paving", 28.6, 7, 38.6, 38.6, Y + 0.02, 0.8, (0.42, 0.42, 0.43))
    floor("paving", 7, 28.4, 28.6, 38.6, Y + 0.02, 0.8, (0.42, 0.42, 0.43))
    sheet("concrete", v(29, 0.3, 26), v(33, 0.3, 26), v(33, 6.4, 10), v(29, 6.4, 10), 1.2, (0.8, 0.8, 0.78))
    for x in (29, 33.2):
        for z in (12, 16, 20):
            high = 0.3 + 6.1 * (26 - z) / 16
            box("concrete", (0.4, high, 0.4), (x, high / 2, z), (0.65, 0.64, 0.6))
        b.quad("concrete", v(x, 0.3, 26), v(x, 0.3, 10), v(x, 7.3, 10), v(x, 1.2, 26), (0.7, 0.7, 0.66))
        b.quad("concrete", v(x, 0.3, 10), v(x, 0.3, 26), v(x, 1.2, 26), v(x, 7.3, 10), (0.7, 0.7, 0.66))
    car(v(31, 1.3, 23), False, -1, (0.5, 0.45, 0.3))
    box("metal", (1.6, 2.5, 1.6), (34.6, 1.4, 28), (0.7, 0.55, 0.1), cell=1)
    b.pane(v(33.9, 1.2, 28.84), X, 1.4, 1.0, True, WARM, Z, 0.99)
    rod("metal", (33.6, 1.2, 28.6), (29.6, 1.2, 28.6), 0.12, (0.9, 0.2, 0.1))
    box("corrugated", (14, 3.6, 5), (15, 2, 33.6), (0.5, 0.55, 0.55), cell=1)
    box("corrugated", (14.6, 0.14, 6.2), (15, 3.9, 34), (0.7, 0.4, 0.25), cell=1)
    for x in (10.6, 15, 19.4):
        b.pane(v(x - 1.6, 0.5, 36.14), X, 3.2, 2.7, True, TUBE, Z, 0.99)
    for x, count in ((23.6, 6), (24.8, 4), (24.2, 5)):
        for i in range(count):
            b.lathe("cloth", [(0.2, 0), (0.42, 0.02), (0.46, 0.13), (0.42, 0.24), (0.2, 0.26)], v(x, Y + i * 0.26, 35.4 + (x == 24.2)), 12, (0.06, 0.06, 0.06))
    p.neon("TIRES", (15, 5, 36.9), True, (1.0, 0.5, 0.08), 1.5, False)
    for x, z in ((36, 32), (36.2, 35.6), (30, 34.6), (36.4, 14)):
        car(v(x, Y, z), True, dice.choice([-1, 1]), dice.choice(CARS["low_middle"]))
    p.cart((26.4, Y, 31.2), (0.6, 0.16, 0.1))
    people(12, 21, 29.4, 37.6, 38.4)
    p.tall_ad((28.75, 7.4, 23.6), 3.4, 11.5, 1, False, 0.2)
    p.billboard((13, 33.4, 12.6), 11, 0, False, 2.4)
    p.tall_ad((12.4, 18, 28.2), 2.2, 8, 2, True, 0.5)
    p.neon("PARK", (28.8, 14.6, 28.4), True, (0.3, 0.6, 1.0), 1.7)


@skin("low_middle")
def bus_depot():
    """A bus depot under a tired roof, and a hostel for people whose bus never came."""
    # The hostel.
    first.panels(v(12.6, 0, 12.8), 11, 11.6, 6, [FADED[3], FADED[2]])
    roof_clutter(v(12.6, 22.5, 12.8), 11, 11.6, 8)
    first.dishes(v(12.6, 22.5, 12.8), 10, 10, 5)
    p.neon("HOSTEL", (18.8, 15.4, 18.8), True, (1.0, 0.2, 0.3), 1.9)
    # The ticket hall.
    at = v(29, 0, 11.8)
    for corner, along, out, long in lot.faces(19, 9.4, at):
        for i in range(round(long / 2.4)):
            b.pane(corner + along * (0.1 + 2.4 * i) + UP * 0.6, along, 2.1, 3.2, dice.random() < 0.85, TUBE, out, 0.7)
        box("concrete", abs(along) * long + abs(out) * 0.4 + UP * 1.6, corner + along * long / 2 + UP * 5, FADED[0], cell=1)
        for i in range(round(long / 2.4) + 1):
            box("concrete", abs(along) * 0.3 + abs(out) * 0.4 + UP * 4.4, corner + along * min(long, 2.4 * i) + UP * 2.2, FADED[0], cell=1)
    floor("roof", 19.5, 7.1, 38.5, 16.5, 5.9, 0.9)
    roof_clutter(v(29, 5.9, 11.8), 19, 9.4, 8)
    p.neon("DEPARTURES", (28.6, 7.3, 16.4), True, (1.0, 0.65, 0.12), 1.7, False, False, dead=0.15)
    # The bays: a wide roof on posts with buses under it and beside it.
    floor("paving", 7, 20, 38.6, 38.6, Y + 0.02, 0.8, (0.4, 0.4, 0.41))
    for z in (21, 27.4):
        for x in (8, 15.6, 23.2, 30.8, 38):
            rod("metal", (x, Y, z), (x, 5.6, z), 0.26, (0.45, 0.42, 0.38), 8)
    for i in range(10):
        x = 7.4 + 3.1 * i
        missing = i in (3, 7)
        tint = dice.choice([(0.6, 0.6, 0.58), (0.7, 0.45, 0.3), (0.5, 0.55, 0.56)])
        if not missing:
            sheet("corrugated", v(x, 5.7, 28.4), v(x + 3.05, 5.7, 28.4), v(x + 3.05, 6.4, 20), v(x, 6.4, 20), 1.1, tint)
            sheet("corrugated", v(x + 3.05, 5.6, 28.4), v(x, 5.6, 28.4), v(x, 6.3, 20), v(x + 3.05, 6.3, 20), 1.5, tint)
    for x in (10, 18, 26, 34):
        box("light", (3, 0.08, 0.14), (x, 5.4, 24), TUBE, glow=tuple(k * 34 for k in TUBE))
    bus(v(14, Y - 0.1, 24))
    bus(v(28.4, Y - 0.1, 24))
    bus(v(15, Y - 0.1, 31.4))
    bus(v(29.4, Y - 0.1, 34.6))
    bus(v(14.4, Y - 0.1, 35.4))
    lot.queue([(8, Y, 27), (22, Y, 27.2)], 13)
    lot.queue([(23.6, Y, 27.6), (37, Y, 27.4)], 12)
    for x in (24, 27.4, 31, 34.6):
        box("deck", (2.4, 0.12, 0.6), (x, 0.65, 29.4))
        people(1, x - 0.8, 29.9, x + 0.8, 30.2)
    p.cart((35.6, Y, 30.2), (0.65, 0.45, 0.12))
    people(12, 22, 28.4, 38, 32)
    fence((7.4, Y, 38.6), (32, Y, 38.6), 2.0, GREY, 0.5)
    p.tall_ad((18.75, 12, 11), 2.8, 14, 1, False, 0.2)
    p.billboard((29.6, 11.6, 11), 11, 3, True, 2.6)
    p.billboard((12, 29.6, 12.8), 10, 2, False, 2.8)
    line((20, 5.75, 16.6), (38, 5.75, 16.6), COLD, 7)
