"""The other looks of the Middle level: long rows, a tower over a supermarket, a tram stop and townhouses."""

import block as b
import high as u
import lot
import parts as p
from block import UP, WARM, X, Z, box, car, cooler, dice, look, rod, roof_clutter, sheet, tower
from lot import v
from skins import CARS, Y, building, fence, floor, line, people, person, pitched, skin

GREY, RED = (0.42, 0.42, 0.42), (0.75, 0.16, 0.07)
PLAIN = dict(
    mat="plaster", trim="plaster", bay=2.8, opening=(0.58, 1.6), sill=0.85, depth=0.22, lit=0.55, ledges=False, bands=True,
    boarded=0, shuttered=0.05, frame=(0.75, 0.74, 0.7), parts=2, lamps=(6, 1, 2, 4),
)  # fmt: skip


def coolers(at, wide, deep, floors, share=0.4):
    for corner, along, out, long in lot.faces(wide, deep, at):
        for f in range(floors):
            for i in range(1, round(long / 2.8)):
                if dice.random() < share * 0.5:
                    cooler(corner + along * 2.8 * i + UP * (3 * f + 1), along, out)


def parked(spots, along_x=False):
    for x, z in spots:
        car(v(x, Y + 0.02, z), along_x, dice.choice([-1, 1]), dice.choice(CARS["middle"]), dice.random() < 0.15)


@skin("middle")
def midrise_rows():
    """Two long rows of the same flat, with gardens and parking between them."""
    for z, deep, floors, tint in ((12.4, 10, 6, (0.88, 0.86, 0.78)), (28.6, 9, 4, (0.95, 0.72, 0.5))):
        at = v(22.6, 0, z)
        tower(at, (31, deep), floors, look(**PLAIN, tint=tint), False)
        box("concrete", (31.3, 0.8, deep + 0.3), at + UP * 0.4, (0.8, 0.8, 0.8), cell=1)
        for i in range(4):
            x = -11.6 + 7.75 * i
            for f in range(1, floors):
                for s in (-1.4, 1.4):
                    spot = at + v(x + 1.4 + s, 3 * f + 0.15, deep / 2)
                    p.balcony(spot, X, Z, 2.5, 1.2, (0.55, 0.55, 0.52), 0.4)
            # The stairwell: a tall strip of light over each front door.
            door = at + v(x + 5.0, 0, deep / 2)
            for f in range(1, floors):
                b.pane(door + v(-0.6, 3 * f + 0.2, 0.03), X, 1.2, 2.2, True, (1, 0.8, 0.5), Z, 0.7)
            box("metal", (1.6, 2.4, 0.2), door + UP * 1.3 + Z * 0.05, (0.2, 0.34, 0.36), cell=1)
            box("concrete", (2.8, 0.2, 1.6), door + UP * 2.9 + Z * 0.8, cell=1)
        coolers(at, 31, deep, floors)
        roof_clutter(at + UP * 3 * floors, 31, deep, 12)
        p.solar(at + v(-8, 3 * floors + 0.1, 0), 8, deep * 0.6)
    floor("grass", 7, 34.2, 38.6, 38.4, Y + 0.02, 0.8, (0.75, 0.95, 0.55))
    floor("paving", 7, 17.8, 38.6, 23.8, Y + 0.02, 0.8, (0.5, 0.5, 0.52))
    parked([(9 + 2.7 * i, 20.6) for i in range(11) if i % 4 != 2])
    for i in range(4):
        x = 13.4 + 7.75 * i
        floor("paving", x + 1.7, 33.2, x + 3.5, 38.6, Y + 0.04, 0.8)
        u.hedge((x - 3.6, Y, 34.4), (x + 1.4, Y, 34.4), 0.7, 0.5)
        u.tree((x - 1.2, Y, 36.6), dice.uniform(4.4, 5.6), 1.5, 420)
    # Washing lines at the open end.
    for z in (35.4, 37.2):
        rod("metal", (34, Y, z), (34, 2.4, z), 0.08, GREY)
        rod("metal", (38, Y, z), (38, 2.4, z), 0.08, GREY)
        for i in range(6):
            tint = dice.choice([(0.8, 0.8, 0.76), (0.3, 0.4, 0.55), (0.6, 0.25, 0.2)])
            box("cloth", (0.5, 0.8, 0.03), (34.5 + i * 0.6, 1.95, z), tint)
    people(12, 8, 34.6, 33, 38)
    p.tall_ad((38.35, 9.4, 12.4), 2.8, 13, 0, False, 0.1)
    p.billboard((26, 21.6, 12.4), 8, 0, True, 1.6)
    p.wide_ad((38.35, 7, 28.6), 6, 1, False)


@skin("middle")
def supermarket_tower():
    """Fourteen floors of flats standing on a supermarket."""
    at = v(23, 0, 23)
    for corner, along, out, long in lot.faces(30, 30, at):
        count = round(long / 2)
        for i in range(count):
            b.pane(corner + along * (2 * i + 0.05) + UP * 0.3, along, 1.9, 3.7, True, (0.95, 1.0, 0.9), out, 0.99)
            box("metal", abs(along) * 0.12 + abs(out) * 0.2 + UP * 4, corner + along * 2 * i + UP * 2, GREY, cell=2)
        middle = corner + along * long / 2
        box("metal", abs(along) * (long + 0.6) + abs(out) * 0.8 + UP * 1.7, middle + UP * 5, (0.1, 0.34, 0.3), cell=1.2)
        box("light", abs(along) * long + abs(out) * 0.08 + UP * 0.08, middle + out * 0.4 + UP * 4.1, (1, 1, 0.9), glow=(14, 14, 12))
    floor("roof", 8, 8, 38, 38, 5.7, 0.9, (1.4, 1.4, 1.4))
    base = v(15.6, 5.7, 15.4)
    tower(base, (14, 13.6), 8, look(**(PLAIN | dict(mat="concrete", bay=2.8, opening=(0.7, 1.7))), tint=(1.2, 1.18, 1.1)), False)
    p.balconies(base + UP * 3, 14, 7, (0.2, 0.8), long=2.6, color=(0.2, 0.45, 0.42), plants=0.3)
    for corner, along, out, long in lot.faces(14, 13.6, base):
        box("concrete", abs(along) * 2.6 + abs(out) * 0.3 + UP * 24, corner + along * long / 2 + UP * 12, (0.3, 0.62, 0.58), cell=2)
    roof = base + UP * 24
    roof_clutter(roof, 14, 13.6, 10)
    # On the lower roof: a garden for the flats, and the shop's machines.
    floor("grass", 9, 24.6, 22, 36.6, 5.74, 0.8, (0.8, 1.0, 0.55))
    for x, z in ((11, 27), (19.6, 27.6), (11.4, 34.6), (19, 34.8)):
        u.tree((x, 5.7, z), 4, 1.3, 340)
    for x, z in ((14.6, 29), (15.6, 33)):
        p.table((x, 5.75, z), (0.6, 0.16, 0.1))
        people(3, x - 1.5, z - 1.5, x + 1.5, z + 1.5, 5.75, [None])
    for x in (26, 30, 34):
        for z in (11, 15.4, 20):
            box("metal", (2.6, 1.5, 2.2), (x, 6.5, z), (0.7, 0.7, 0.7), cell=0.8)
            b.lathe("metal", [(0.8, 0), (0.85, 0.3), (0.7, 0.32), (0, 0.2)], v(x, 7.25, z), 14, (0.25, 0.25, 0.26))
        rod("metal", (x, 6.2, 9), (x, 6.2, 22), 0.6, (0.6, 0.6, 0.6), 8)
    p.solar((31, 5.75, 30.6), 12, 11)
    fence((8, 5.7, 37.8), (37.8, 5.7, 37.8), 1.1, GREY, 0.9)
    fence((37.8, 5.7, 37.8), (37.8, 5.7, 8), 1.1, GREY, 0.9)
    p.neon("GRISTWELL", (23, 5, 38.55), True, (1.0, 0.75, 0.4), 1.1, False, False)
    p.neon("FRESH", (38.55, 5, 24), False, (0.7, 1.0, 0.7), 1.1, False, False)
    p.tall_ad((22.85, 19, 10.8), 2.4, 13, 1, False, 0.2)
    p.billboard((15, 33.4, 15), 8, 1, False, 1.6)
    for x in (28, 30, 31):
        for i in range(4):
            box("metal", (0.55, 0.6, 0.9), (x + i * 0.35, 0.75, 38.75), (0.6, 0.6, 0.62), cell=9)
    people(14, 9, 38.4, 37, 39.2)


def tram(at, along_x, cars=3, tint=(0.85, 0.82, 0.74), stripe=RED):
    at = v(*at)
    along = X if along_x else Z
    over = X + Z - along
    for i in range(cars):
        middle = at + along * (i - (cars - 1) / 2) * 5.6
        box("metal", along * 5.3 + over * 2.4 + UP * 2.5, middle + UP * 1.75, tint, cell=1)
        box("metal", along * 5.34 + over * 2.45 + UP * 0.5, middle + UP * 0.9, stripe, cell=1)
        for out, way, half in ((Z, X, 2.65 if along_x else 1.2), (X, -Z, 1.2 if along_x else 2.65)):
            far = 1.2 if (out is Z) == along_x else 2.65
            if half > 2:
                b.pane(middle + out * (far + 0.03) - way * 2.4 + UP * 1.55, way, 4.8, 1.05, True, (1.0, 0.9, 0.7), out, 0.7)
        box("metal", along * 3 + over * 1.4 + UP * 0.35, middle + UP * 3.15, (0.5, 0.5, 0.5), cell=1)
        if i:
            box("metal", along * 0.4 + over * 2 + UP * 2.2, middle - along * 2.8 + UP * 1.7, (0.1, 0.1, 0.1), cell=2)
    front = at + along * (cars * 5.6 / 2 - 0.12)
    box("light", along * 0.05 + over * 1.9 + UP * 0.9, front + UP * 2.1, (0.08, 0.1, 0.12))
    for s in (-0.8, 0.8):
        box("light", along * 0.08 + over * 0.3 + UP * 0.2, front + over * s + UP * 0.95, (1, 0.95, 0.8), glow=(26, 24, 19))
    box("light", along * 0.06 + over * 1.4 + UP * 0.28, front + UP * 2.78, (1, 0.6, 0.1), glow=(9, 5, 1))


@skin("middle")
def tram_plaza():
    """A square where two tram lines meet, with offices and flats around it."""
    roof = building((14, 0, 14), 13, 13, 7, look(**(PLAIN | dict(mat="concrete", bay=2.6, opening=(0.9, 1.7), lit=0.65)), tint=(1.1, 1.12, 1.15)), u.lobby)
    roof_clutter(roof, 13, 13, 9)
    for corner, along, out, long in lot.faces(13, 13, (14, 4.5, 14)):
        for i in range(6):
            box("concrete", abs(along) * 0.3 + abs(out) * 0.5 + UP * 21, corner + along * 2.6 * i + UP * 10.5, (0.55, 0.62, 0.68), cell=2)
    roof = building((12.4, 0, 30), 9.6, 15.6, 5, look(**PLAIN, tint=(0.62, 0.74, 0.64)))
    p.balconies(v(12.4, 7.5, 30), 9.6, 4, (0.5,), long=3.4, plants=0.4)
    roof_clutter(roof, 9.6, 15.6, 9)
    roof = building((31, 0, 12.4), 14.4, 9.8, 3, look(**PLAIN, tint=(0.95, 0.82, 0.55)))
    roof_clutter(roof, 14.4, 9.8, 9)
    floor("paving", 18.4, 18.6, 38.8, 38.8, Y + 0.02, 1.4, (1.1, 1.05, 0.98))
    # Rails, wires and the trams.
    for z in (24.4, 34.2):
        for s in (-0.75, 0.75):
            box("steel", (56, 0.04, 0.12), (34, Y + 0.05, z + s), (0.7, 0.7, 0.72), cell=2)
        rod("metal", (6, 6.4, z), (62, 6.4, z), 0.04, GREY)
        for x in (20, 29, 38):
            rod("metal", (x, Y, z - 1.9), (x, 6.9, z - 1.9), 0.16, GREY, 6)
            rod("metal", (x, 6.7, z - 1.9), (x, 6.5, z), 0.07, GREY)
    tram((29.6, Y, 24.4), True)
    tram((31, Y, 34.2), True, 2, (0.8, 0.84, 0.84), (0.1, 0.36, 0.5))
    # The stop: two long roofs over a platform, and a clock.
    box("concrete", (17, 0.3, 4.2), (29.4, Y + 0.12, 29.2), cell=1)
    for x in (22.6, 27, 31.6, 36):
        rod("metal", (x, Y, 29.2), (x, 3.5, 29.2), 0.2, (0.2, 0.34, 0.36), 8)
    for s in (-1, 1):
        sheet("metal", v(21.4, 3.5, 29.2), v(37.2, 3.5, 29.2), v(37.2, 4.1, 27.0), v(21.4, 4.1, 27.0), 1, (0.2, 0.34, 0.36)) if s < 0 else sheet(
            "metal", v(21.4, 4.1, 31.4), v(37.2, 4.1, 31.4), v(37.2, 3.5, 29.2), v(21.4, 3.5, 29.2), 1, (0.2, 0.34, 0.36)
        )
        line((22, 3.4, 29.2 + s * 1.2), (36.6, 3.4, 29.2 + s * 1.2), (1, 1, 0.92), 26)
    for x in (24.6, 29.4, 34):
        box("deck", (2.2, 0.12, 0.5), (x, 0.85, 29.2))
    people(18, 22, 27.8, 36.6, 30.8, Y + 0.28, [None])
    rod("metal", (20.4, Y, 29.2), (20.4, 5, 29.2), 0.2, GREY, 8)
    lot.globe("light", (20.4, 5.4, 29.2), 0.65, (1, 0.96, 0.85), (5, 4.6, 3.8), 16)
    for x, z in ((21, 37.4), (26, 37.4), (37.6, 37.4), (37.6, 20.6)):
        u.tree((x, Y, z), 5, 1.4, 420)
    for x, color in ((22.6, (0.2, 0.36, 0.36)), (30, (0.6, 0.16, 0.1))):
        p.cart((x, Y, 20.6), color)
    people(16, 20, 35.8, 38, 38.4)
    p.tall_ad((20.75, 17, 13), 2.6, 13, 3, False, 0.4)
    p.wide_ad((31, 11, 17.6), 6.6, 1, True)
    p.wide_ad((17.5, 11, 30), 6.6, 3, False)
    p.neon("LAGOON", (17.8, 13.6, 37.2), True, (0.2, 0.8, 1.0), 1.2)


@skin("middle")
def townhouses():
    """Narrow brick and plaster houses, each in a color its owner was allowed to choose."""
    tints = [(0.95, 0.78, 0.55), (0.55, 0.68, 0.72), (0.9, 0.88, 0.8), (0.78, 0.42, 0.32), (0.62, 0.72, 0.56), (0.85, 0.62, 0.5)]
    roofs = [(0.4, 0.4, 0.42), (0.6, 0.3, 0.22), (0.32, 0.34, 0.36)]
    # Three rows of five, all facing the street in front of them.
    for z, floors in ((11, 4), (21.4, 3), (32, 3)):
        for i in range(5):
            x = 10 + 6.25 * i
            tint = tints[(i * 5 + round(z)) % 6]
            brick = dice.random() < 0.5
            at = v(x, 0, z)
            tall = floors + dice.choice([0, 0, 1])
            style = look(**(PLAIN | dict(mat="brick" if brick else "plaster", bay=2.05, opening=(0.6, 1.7), bands=False)), tint=(1.5, 1.2, 1.05) if brick else tint, parapet=False)
            tower(at + UP * 0.7, (6.15, 6.4), tall, style, False)
            top = at + UP * (0.7 + 3 * tall)
            pitched(top, 6.15, 6.4, 2.5, dice.choice(roofs), (1.5, 1.2, 1.05) if brick else tint, end="brick" if brick else "plaster", over=0.3)
            box("brick", (0.9, 2.2, 0.7), top + v(-2.3, 2.0, -0.8), (1.2, 1.0, 0.9), cell=1)
            box("concrete", (6.2, 0.8, 6.5), at + UP * 0.4, (0.7, 0.7, 0.7), cell=1)
            # Steps, a front door with a lamp, a small roof window, and a garden with a hedge.
            door = at + v(-1.9, 0.7, 3.2)
            for s in range(4):
                box("concrete", (1.5, 0.18, 0.4), door + v(0, -0.1 - s * 0.16, 0.25 + s * 0.35), cell=1)
            box("metal", (1.15, 2.3, 0.14), door + UP * 1.15, dice.choice([(0.6, 0.12, 0.08), (0.08, 0.2, 0.3), (0.1, 0.3, 0.2), (0.9, 0.7, 0.1)]), cell=2)
            box("light", (0.22, 0.26, 0.16), door + v(0.85, 2.2, 0.1), WARM, glow=u.glow_of(WARM, 45))
            box("plaster", (1.6, 1.5, 1.6), top + v(1, 1.0, 2.0), tint, cell=1)
            box("light", (1.0, 0.9, 0.05), top + v(1, 1.0, 2.82), WARM, glow=u.glow_of(WARM, 2.4 if dice.random() < 0.6 else 0.1))
            floor("grass", x - 0.9, z + 3.3, x + 3, z + 5.3, Y + 0.03, 0.8, (0.8, 1.0, 0.55))
            u.hedge((x - 0.8, Y, z + 5.4), (x + 2.9, Y, z + 5.4), 0.7, 0.4)
            if dice.random() < 0.5:
                u.tree((x + 1.6, Y, z + 4.3), 3.2, 1.1, 260)
            b.rubbish(v(x - 2.6, Y, z + 5.2), 2)
    parked([(9.6, 18.0), (16, 17.9), (28, 18), (34.6, 17.9)], True)
    parked([(12, 28.5), (22, 28.4), (27.4, 28.5)], True)
    people(12, 8, 37.6, 37, 38.8)
    people(6, 8, 27, 37, 28)
    p.wide_ad((38.35, 7.6, 32), 4.6, 0, False)
    p.wide_ad((38.35, 8, 11), 4.8, 2, False)
    p.wide_ad((38.35, 7.6, 21.4), 4.6, 1, False)
    person(33, 39)
