"""The other looks of the High-middle level: courtyard flats, slim towers, design offices and a school."""

import block as b
import high as u
import lot
import parts as p
from block import UP, X, Z, box, dice, drape, lathe, look, rod, sheet, tower
from high import SOFT
from lot import v
from skins import Y, building, fence, floor, line, people, person, pitched, skin

DARK, CREAM, BRICK = (0.13, 0.14, 0.15), (0.95, 0.9, 0.8), (1.5, 1.35, 1.25)
TILE, LEAD = (0.75, 0.32, 0.2), (0.35, 0.37, 0.4)
AWNINGS = [(0.12, 0.3, 0.24), (0.55, 0.16, 0.1), (0.14, 0.2, 0.36)]


def awnings(corner, along, out, spots):
    for x in spots:
        a = corner + along * (x - 1.6) + UP * 3.35 + out * 0.15
        drape(a, along * 3.2, out * 1.4 - UP * 0.5, dice.choice(AWNINGS), 0.03)


@skin("high_middle")
def courtyard_flats():
    """Three wings of flats around a courtyard full of cafés."""
    wings = [((13.2, 0, 13.2), 12.4, 12.4, 5, CREAM, X), ((13.2, 0, 29), 12.4, 19, 4, (1.0, 0.82, 0.62), Z), ((29.2, 0, 13.2), 19, 12.4, 4, (0.9, 0.95, 0.9), X)]
    for at, wide, deep, floors, tint, ridge in wings:
        style = look(
            mat="pale", tint=tint, trim="stone", bay=2.7, opening=(0.5, 2.0), sill=0.5, depth=0.3, lit=0.6, ledges=False,
            bands=True, boarded=0, shuttered=0, frame=(0.8, 0.8, 0.76), parts=2, lamps=(6, 0, 1, 5), parapet=False,
        )  # fmt: skip
        roof = building(at, wide, deep, floors, style, u.lobby, shop=True)
        pitched(roof, wide, deep, 3.4, TILE, tint, ridge, end="pale", over=0.7)
        for corner, along, out, long in lot.faces(wide, deep, at):
            awnings(corner, along, out, [2.4 + 4.6 * i for i in range(int(long / 4.6))])
            for f in range(1, floors):
                for x in range(2, round(long / 2.7), 3):
                    p.balcony(corner + along * 2.7 * (x + 0.5) + UP * (4.6 + 3 * f), along, out, 2.3, 1.1, DARK, 0.7)
        # Windows in the roof.
        for i in range(3):
            shift = (i - 1) * max(wide, deep) * 0.28
            spot = roof + (v(shift, 1.4, deep * 0.27) if ridge is X else v(wide * 0.27, 1.4, shift))
            face = Z if ridge is X else X
            box("pale", (1.7, 1.9, 1.7), spot, tint, cell=1)
            box("light", abs(face) * 0.05 + (X + Z - abs(face)) * 1.1 + UP * 1.1, spot + face * 0.87, SOFT, glow=u.glow_of(SOFT, 3))
    floor("flagstone", 19.6, 19.6, 38.8, 38.8, Y + 0.02, 0.9, (1.1, 1.0, 0.9))
    lathe("stone", [(2.2, 0), (2.2, 0.6), (1.9, 0.6), (1.9, 0.5), (0, 0.5)], (29, Y, 29), 24)
    u.tree((29, Y + 0.4, 29), 7.5, 2.6, 1000)
    for x, z in ((23, 24), (26, 22.6), (30, 22.8), (34, 23), (22.8, 28), (22.6, 32), (23.4, 36), (27, 34.6), (32, 33.6), (35.6, 28), (35.4, 36)):
        p.table((x, Y, z), dice.choice([CREAM, (0.6, 0.16, 0.1), (0.12, 0.3, 0.26)]))
        people(dice.randint(1, 2), x - 1.2, z - 1.2, x + 1.2, z + 1.2)
    for x, z in ((36.8, 32), (32, 37), (26, 37.4), (37.2, 37.2)):
        u.tree((x, Y, z), 5, 1.4, 420)
    for i in range(4):
        k = 21.5 + i * 4
        p.string_lights((19.8, 6.4, k), (29, 5.4, 29), 0.9, count=11)
        p.string_lights((k, 6.4, 19.8), (29, 5.4, 29), 0.9, count=11)
    p.wide_ad((19.8, 9.4, 34), 4.6, 0, False)
    p.wide_ad((34, 9.4, 19.8), 4.6, 1, True)
    p.neon("BETTERKIN", (38.9, 9, 15), False, (1.0, 0.3, 0.55), 1.0)


def condo(at, wide, floors, tint, twist, crown):
    """A slim tower with balconies that move from side to side as it rises."""
    at = v(*at)
    p.ground_floor(at, wide + 0.6, wide + 0.6, u.lobby)
    style = look(**(u.SUITE | dict(mat="pale", tint=tint, bay=wide / 4, opening=(0.88, 2.3), lit=0.6, bands=False, frame=DARK, lamps=(5, 1, 1, 5))))
    tower(at + UP * 4.5, (wide, wide), floors, style, False)
    for corner, along, out, long in lot.faces(wide, wide, at + UP * 4.5):
        for f in range(floors):
            edge = corner + along * long / 2 + UP * 3 * f
            box("pale", abs(along) * (long + 0.2) + abs(out) * 0.25 + UP * 0.28, edge, tint, cell=1.2)
            shift = (f % twist - (twist - 1) / 2) * long * 0.5 / twist
            p.balcony(edge + along * shift + UP * 0.1, along, out, long * 0.5, 1.4, DARK, 0.6)
    roof = at + UP * (4.5 + 3 * floors)
    u.slab(roof + UP * 0.05, wide + 0.5, wide + 0.5, 0.4)
    lot.edges(wide + 0.5, wide + 0.5, roof + UP * 0.1, crown, 10)
    for corner, along, _, long in lot.faces(wide, wide, roof):
        u.rail(corner, corner + along * long)
    u.tree(roof + v(-wide * 0.3, 0, wide * 0.3), 2.8, 1, 220)
    p.table(roof + v(wide * 0.25, 0, wide * 0.25), CREAM)
    p.solar(roof + v(0, 0.1, -wide * 0.22), wide * 0.7, wide * 0.4)


@skin("high_middle")
def condo_towers():
    """Three slim towers in a small park with a playground."""
    condo((13.6, 0, 13.6), 10.5, 9, (0.95, 0.95, 0.92), 3, SOFT)
    condo((12.8, 0, 31.6), 9, 7, (0.72, 0.78, 0.8), 2, (0.5, 0.85, 1.0))
    condo((31.4, 0, 13), 9.6, 5, (0.95, 0.74, 0.56), 3, SOFT)
    floor("grass", 19.6, 20, 38.6, 38.6, Y + 0.02, 0.8, (0.85, 1.1, 0.6))
    for a in ((19.6, 28, 38.6, 30), (27.6, 20, 29.6, 38.6)):
        floor("flagstone", *a, Y + 0.05, 1)
    lathe("flagstone", [(3.4, 0.06), (0, 0.07)], (28.6, Y, 29), 26)
    floor("deck", 31.4, 31.6, 37.4, 37.4, Y + 0.05, 0.8, (1.2, 0.9, 0.7))
    # A slide, swings and a climbing frame.
    for x in (32.4, 34):
        rod("steel", (x, Y, 35.8), (x, 2.6, 35.8), 0.1, (0.9, 0.25, 0.1))
    box("steel", (1.7, 0.1, 1.2), (33.2, 1.9, 35.4), (0.95, 0.7, 0.1))
    sheet("steel", v(32.8, 0.3, 32.8), v(33.6, 0.3, 32.8), v(33.6, 1.9, 34.8), v(32.8, 1.9, 34.8), 0.6, (0.1, 0.5, 0.75))
    for z in (32.8, 36):
        for s in (-0.7, 0.7):
            rod("steel", (36 + s, Y, z), (36, 2.8, z), 0.1, (0.1, 0.5, 0.75))
    rod("steel", (36, 2.8, 32.8), (36, 2.8, 36), 0.1, (0.1, 0.5, 0.75))
    for z in (33.7, 35):
        box("steel", (0.3, 0.06, 0.6), (36, 0.75, z), (0.9, 0.25, 0.1))
        for s in (-0.25, 0.25):
            rod("steel", (36, 0.75, z + s), (36, 2.8, z + s), 0.03)
    for x, z in ((21, 22), (24.6, 24.6), (32.6, 22.4), (36.8, 24.6), (21, 32), (24.6, 35.8), (21.4, 37.4), (31.6, 26.6), (36.6, 28)):
        u.tree((x, Y, z), dice.uniform(4.4, 6.6), dice.uniform(1.3, 1.9), 460)
    u.hedge((19.8, Y, 38.7), (27.2, Y, 38.7), 0.7, 0.5)
    u.hedge((38.7, Y, 27.6), (38.7, Y, 20.4), 0.7, 0.5)
    for x, z in ((26, 28.2), (31.6, 30.6), (27, 33)):
        box("deck", (1.8, 0.12, 0.5), (x, 0.65, z))
    people(16, 22, 27, 37, 37)
    p.tall_ad((18.95, 16, 13), 2.4, 10, 1, False, 0.05)
    p.wide_ad((13, 8.6, 36.7), 4.8, 3, True)
    p.wide_ad((31.4, 7.5, 18.4), 4.8, 2, True)


@skin("high_middle")
def design_offices():
    """Offices stacked like boxes someone forgot to line up, and a studio with a saw-tooth roof."""
    y = 4.5
    p.ground_floor(v(14.4, 0, 14.6), 14, 14, u.lobby, shop=True)
    colors = [(0.95, 0.95, 0.92), (0.95, 0.6, 0.18), (0.3, 0.33, 0.36), (0.95, 0.95, 0.92), (0.22, 0.5, 0.5)]
    shifts = [(0, 0), (1.8, 0.8), (-0.6, 1.8), (1.4, -0.4), (-0.8, 0.8)]
    for i, (tint, (dx, dz)) in enumerate(zip(colors, shifts)):
        floors = 2 if i % 2 == 0 else 1
        side = 13.6 - i * 0.7
        at = v(14.4 + dx, y, 14.6 + dz)
        style = look(
            mat="pale", tint=tint, trim="pale", bay=side / 5, opening=(0.86, 2.2), sill=0.4, depth=0.45, lit=0.65, ledges=False,
            bands=False, boarded=0, shuttered=0, frame=DARK, parts=1, lamps=(3, 3, 1, 5), parapet=False,
        )  # fmt: skip
        tower(at, (side, side), floors, style, False)
        u.slab(at + UP * (3 * floors + 0.3), side + 0.5, side + 0.5, 0.3)
        for corner, along, out, long in lot.faces(side, side, at):
            line(corner + out * 0.1, corner + along * long + out * 0.1, power=9)
        y += 3 * floors + 0.3
    box("steel", (4, 1.6, 4), (13, y + 0.9, 14), (0.6, 0.6, 0.6), cell=1)
    # The studio.
    at = v(13.6, 0, 31)
    style = look(
        mat="brick", tint=BRICK, trim="stone", bay=3.4, opening=(0.8, 2.3), sill=0.4, depth=0.35, lit=0.75, ledges=False,
        bands=True, boarded=0, shuttered=0, frame=DARK, parts=4, lamps=(5, 1, 0, 6), parapet=False,
    )  # fmt: skip
    roof = building(at, 13.6, 13.6, 1, style, u.lobby, shop=True)
    for i in range(4):
        z = 5.1 - i * 3.4
        a, c = roof + v(-6.8, 0, z + 1.7), roof + v(6.8, 0, z + 1.7)
        b.pane(a + UP * 0.1, X, 13.6, 2.0, True, SOFT, Z, 0.7)
        sheet("steel", a + UP * 2.2, c + UP * 2.2, c - Z * 3.4, a - Z * 3.4, 1, (0.6, 0.62, 0.64))
        b.quad("brick", c, c - Z * 3.4, c + UP * 2.2, c + UP * 2.2, BRICK)
    # A low showroom on the right.
    for corner, along, out, long in lot.faces(13, 11, (31.6, 0, 13)):
        u.lobby(corner, along, out, long, True, 5.8)
    u.slab((31.6, 6.1, 13), 15, 13, 0.5, "grass")
    p.solar((31, 6.2, 11), 10, 5)
    for x in (27, 30.4, 34, 37):
        u.tree((x, 6.1, 17.4), 2.6, 0.9, 200)
    floor("flagstone", 21.4, 20.4, 38.8, 38.8, Y + 0.02, 1.2, (0.9, 0.9, 0.9))
    # The sculpture nobody asked for: three rings.
    for i, (radius, color) in enumerate(((2.8, (0.95, 0.3, 0.06)), (2.0, (0.95, 0.3, 0.06)), (1.3, (0.95, 0.3, 0.06)))):
        lot.ring(v(30, Y + 0.6 + radius, 30.6), radius, color, (1, 0.25 * i, 0.5 - 0.5 * i), 30, width=0.36, mat="steel")
    lathe("stone", [(2.4, 0), (2.4, 0.5), (0, 0.5)], (30, Y, 30.6), 28)
    lot.ring(v(30, Y + 0.12, 30.6), 2.5, SOFT, count=28, power=16, width=0.08)
    for x, z in ((23.6, 23.4), (28, 23), (36.8, 23.4), (23.6, 36.8), (36.8, 36.8), (36.8, 30)):
        u.planter((x - 1, Y, z), (x + 1, Y, z), 0.5, 1, 4)
    people(18, 23, 22, 37.5, 38)
    p.neon("LAGOON", (31.6, 5.4, 18.9), True, (0.3, 0.95, 0.9), 1.0, False, False)
    p.tall_ad((21.3, 10, 31), 2.4, 9, 2, False, 0.4)
    p.wide_ad((14, 8, 38.4), 4.6, 1, True)


@skin("high_middle")
def school():
    """A private school with a clock tower and a court nobody may walk on."""
    style = look(
        mat="brick", tint=(1.7, 1.2, 1.0), trim="stone", bay=2.8, opening=(0.58, 2.1), sill=0.6, depth=0.35, lit=0.6, ledges=True,
        bands=True, boarded=0, shuttered=0, frame=(0.85, 0.85, 0.8), parts=2, lamps=(6, 0, 1, 5), parapet=False,
    )  # fmt: skip
    style["ledges"] = False
    for (x, z), wide, deep, floors, ridge in (((23.4, 12.6), 31, 10.6, 3, X), ((12.4, 28), 10.6, 19.6, 2, Z)):
        at = v(x, 0, z)
        tower(at, (wide, deep), floors + 1, style, False)
        roof = at + UP * 3 * (floors + 1)
        pitched(roof, wide, deep, 4.2, LEAD, (1.7, 1.2, 1.0), ridge, over=0.6)
        for corner, along, out, long in lot.faces(wide, deep, at):
            box("stone", abs(along) * long + abs(out) * 0.3 + UP * 0.9, corner + along * long / 2 + UP * 0.45, cell=1)
            for i in range(1, round(long / 5.6)):
                box("brick", abs(along) * 0.5 + abs(out) * 0.7 + UP * 3 * (floors + 1), corner + along * 5.6 * i + UP * 1.5 * (floors + 1), (1.6, 1.15, 0.95), cell=1.5)
    # The clock tower and the front door.
    at = v(20.6, 0, 19)
    tower(at, (5.6, 5.6), 7, style | dict(bay=2.8, lit=0.4), False)
    top = at + UP * 21
    box("stone", (6.2, 0.5, 6.2), top, cell=1)
    for face, along in ((X, Z), (Z, X)):
        lot.ring(top - UP * 2.4 + face * 2.95, 1.35, CREAM, face, 24, width=0.22, mat="steel")
        lathe_at = top - UP * 2.4 + face * 2.86
        rod("light", lathe_at, lathe_at + face * 0.06, 2.5, CREAM, 24, glow=(2.6, 2.3, 1.8))
        rod("steel", lathe_at + face * 0.12, lathe_at + face * 0.12 + UP * 1.0, 0.12, DARK)
        rod("steel", lathe_at + face * 0.12, lathe_at + face * 0.12 + along * 0.7, 0.12, DARK)
    for corner, along, _, _ in lot.faces(5.6, 5.6, top):
        out = X + Z - abs(along)
        for s in (0, 5.6):
            box("stone", (0.6, 2.4, 0.6), corner + along * s + UP * 1.3 - out * 0.3, cell=1)
    lathe("steel", [(4.4, 2.4), (0.2, 8.0), (0, 9.6)], top, 4, LEAD)
    box("light", (0.5, 0.5, 0.5), top + UP * 1.4, SOFT, glow=u.glow_of(SOFT, 40))
    box("stone", (4, 4, 1.4), (20.6, 2.1, 22.2), cell=1)
    box("deck", (2, 2.8, 0.2), (20.6, 1.6, 22.95), (0.5, 0.3, 0.25))
    for i in range(4):
        box("stone", (4.6, 0.18, 0.5), (20.6, Y + 0.6 - i * 0.18, 23.2 + i * 0.45), cell=1)
    # The court, a lawn and a fence with a gate.
    floor("smooth", 24.8, 21, 38, 29.4, Y + 0.03, 1, (0.25, 0.5, 0.42))
    white = (0.9, 0.9, 0.85)
    for a, c in (((25.4, 21.6), (37.4, 21.6)), ((25.4, 28.8), (37.4, 28.8)), ((25.4, 21.6), (25.4, 28.8)), ((37.4, 21.6), (37.4, 28.8)), ((31.4, 21.6), (31.4, 28.8))):
        rod("light", v(a[0], Y + 0.05, a[1]), v(c[0], Y + 0.05, c[1]), 0.1, white)
    lot.ring((31.4, Y + 0.05, 25.2), 1.6, white, count=24, power=0, width=0.09)
    for x, s in ((25.2, 1), (37.6, -1)):
        rod("steel", (x, Y, 25.2), (x, 3.4, 25.2), 0.14, DARK)
        box("steel", (0.08, 1.1, 1.7), (x + 0.5 * s, 3.4, 25.2), white)
        lot.ring((x + 0.9 * s, 3.05, 25.2), 0.28, (0.95, 0.3, 0.06), UP, 12, width=0.06, mat="steel")
    floor("grass", 24.2, 30.6, 38.2, 38.4, Y + 0.03, 0.8, (0.85, 1.15, 0.6))
    for x, z in ((26, 32.4), (30.4, 36.6), (36.6, 32.4), (36.8, 37), (20, 37)):
        u.tree((x, Y, z), dice.uniform(5, 7), 1.9, 600)
    for a, c in (((18, Y, 38.7), (38.8, Y, 38.7)), ((38.8, Y, 38.7), (38.8, Y, 19))):
        fence(a, c, 1.9, DARK, 0.45)
    people(10, 26, 22, 37, 28, umbrellas=[None])
    people(8, 19, 25, 23, 36)
    # The school bus.
    at = v(31.5, 0, 41.9)
    yellow = (1.0, 0.6, 0.06)
    box("steel", (8.4, 2.3, 2.3), at + UP * 1.6, yellow, cell=1)
    box("steel", (1.4, 1.1, 2.1), at + v(4.8, 1.05, 0), yellow, cell=1)
    b.pane(at + v(-3.9, 1.6, 1.17), X, 7.6, 0.8, True, SOFT, Z, 0.7)
    box("light", (0.05, 0.7, 1.9), at + v(4.23, 2.25, 0), (0.1, 0.12, 0.14))
    box("steel", (8.5, 0.12, 2.36), at + UP * 1.3, DARK, cell=1)
    for x in (-2.8, 3.8):
        for s in (-1, 1):
            hub = at + v(x, 0.48, s * 1.1)
            rod("steel", hub - Z * 0.12, hub + Z * 0.12, 0.95, (0.05, 0.05, 0.05), 14)
    p.wide_ad((12.6, 7.4, 38.2), 4.6, 2, True)
    p.wide_ad((38.9, 8.4, 12.6), 4.6, 3, False)
    person(30.6, 39.2)
