"""The other looks of the High level: spires, villas, a marina club and a hotel under a park."""

import math

import block as b
import high as u
import lot
import parts as p
from block import UP, X, Z, box, dice, lathe, look, rod, tower
from high import BRONZE, CHARCOAL, SOFT, SUITE
from lot import v
from skins import Y, fence, floor, line, people, person, skin

PEARL = (2.2, 2.1, 1.95)
SHADES = [(0.07, 0.07, 0.08), (0.75, 0.72, 0.66), None]


def glass_tower(at, wide, deep, floors, crown=2.4, bay=2.0):
    """A slim tower of glass with fins and a glowing crown. Returns the middle of its roof."""
    at = v(*at)
    for corner, along, out, long in lot.faces(wide, deep, at):
        u.lobby(corner, along, out, long, high=5.2)
    style = look(**(SUITE | dict(bay=bay, opening=(0.96, 2.6), sill=0.2, bands=False, lit=0.5)))
    tower(at + UP * 5.2, (wide, deep), floors, style, False)
    high = floors * 3
    for corner, along, out, long in lot.faces(wide, deep, at + UP * 5.2):
        u.fins(corner, along, out, long, high + crown, round(long / 4), 0.45)
        for i in range(4, floors, 4):
            u.strip(corner + along * long / 2 + UP * 3 * i + out * 0.1, along, long, 9)
    roof = at + UP * (5.2 + high)
    u.slab(roof + UP * 0.1, wide + 0.3, deep + 0.3, 0.3)
    lot.edges(wide + 0.4, deep + 0.4, roof + UP * crown, SOFT, 16)
    box("steel", (wide * 0.5, 1.6, deep * 0.4), roof + (-0.6, 0.9, -0.8), (0.7, 0.7, 0.7), cell=1)
    return roof


@skin("high")
def glass_spires():
    """Two glass spires joined by a bridge, beside a long pool."""
    back = glass_tower((14, 0, 13.4), 10, 10, 9)
    glass_tower((14, 0, 31), 10, 10, 6)
    rod("steel", back, back + UP * 9, 0.22, BRONZE, 8)
    box("light", (0.25, 0.25, 0.25), back + UP * 9, (1, 0.2, 0.15), glow=(8, 1, 0.8))
    # The bridge, with a garden inside.
    for y in (17.2, 20.6):
        box("stone", (4.4, 0.4, 8.2), (15.6, y, 22.2), cell=1)
        line((17.9, y - 0.15, 18.2), (17.9, y - 0.15, 26.2), power=18)
    b.pane(v(17.75, 17.4, 26.2), -Z, 8, 3, True, SOFT, X, 0.7)
    for z in (20, 22.2, 24.4):
        u.tree((15.6, 17.4, z), 2.6, 0.9, 150)
    # A low gallery on the right, with a roof you can walk on.
    for corner, along, out, long in lot.faces(15, 11, (30.6, 0, 13.4)):
        u.lobby(corner, along, out, long, True, 5.4)
    u.slab((30.6, 5.7, 13.4), 17, 13, 0.4, "deck")
    lot.edges(17, 13, v(30.6, 5.5, 13.4), SOFT, 14)
    u.rail((22.4, 5.7, 19.7), (38.9, 5.7, 19.7))
    u.rail((38.9, 5.7, 19.7), (38.9, 5.7, 7.1))
    for x in (24.5, 28, 31.5, 35):
        u.parasol((x, 5.7, 17.4))
    u.planter((23.5, 5.7, 9), (37, 5.7, 9), 0.5, 5, 3.2)
    # The pool in the yard, with stones to cross it.
    floor("deck", 21, 22, 38.4, 38.4)
    u.pool((30, Y, 30.4), 13, 7.5)
    for i in range(6):
        box("stone", (1.1, 0.16, 1.1), (30, Y + 0.38, 27.4 + i * 1.3))
    for x in (23.2, 27.6, 32, 36.6):
        u.tree((x, Y, 24), 5.4, 1.7, 520)
        u.tree((x, Y, 36.6), 4.6, 1.4, 380)
    for x in (24.6, 26.2, 34, 35.6):
        u.lounger((x, Y, 35.4), 0.0)
    b.sign(dict(at=(19.15, 14, 13.4), size=(2.4, 9.6, 1), side=False, wide=False, which=1, scroll=0.05))
    people(8, 22, 34.6, 37, 38, umbrellas=SHADES)


def villa(at, wide, deep, floors=2):
    """A house of glass and pale stone with deep, flat roofs."""
    at = v(*at)
    for level in range(floors):
        shrink = level * 2.6
        w, d = wide - shrink, deep - shrink * 0.6
        middle = at + v(-shrink / 2, 3.4 * level, -shrink * 0.3)
        for corner, along, out, long in lot.faces(w, d, middle):
            u.lobby(corner, along, out, long, high=3.3)
        box("stone", (0.5, 3.4, d + 0.8), middle + v(-w / 2, 1.7, 0), cell=1)
        u.slab(middle + UP * 3.4, w + 1.8, d + 1.8, 0.3, "deck" if level < floors - 1 else "pale")
        lot.edges(w + 1.7, d + 1.7, middle + UP * 3.2, SOFT, 10)
    return at + UP * 3.4 * floors


@skin("high")
def deck_villas():
    """Villas on a stone deck, four metres above everyone else's street."""
    high = 4.2
    for corner, along, out, long in lot.faces(31, 31, (22.6, 0, 22.6)):
        for i in range(round(long / 3.1)):
            middle = corner + along * 3.1 * (i + 0.5) + UP * high / 2
            box("stone", abs(along) * 3.0 + abs(out) * 0.4 + UP * high, middle, (0.95, 0.95, 0.95), cell=1)
            if i % 2:
                box("light", abs(along) * 0.12 + abs(out) * 0.1 + UP * 1.6, middle + out * 0.24, SOFT, glow=u.glow_of(SOFT, 14))
    u.slab((22.6, high, 22.6), 31.4, 31.4, 0.35, "flagstone")
    lot.edges(31.6, 31.6, v(22.6, high - 0.3, 22.6), SOFT, 10)
    # The garage, where the only way in is by car.
    box("steel", (5, 3, 0.3), (12.5, 1.6, 38.3), (0.25, 0.25, 0.26), cell=1)
    line((10, 3.2, 38.55), (15, 3.2, 38.55), power=26)
    box("steel", (1.2, 2.2, 1.2), (16.6, Y + 1.1, 38.9), CHARCOAL)
    person(17.6, 39.1)
    y = high
    villa((14.6, y, 14), 11, 9, 3)
    villa((31.4, y, 13), 10, 8)
    villa((13.6, y, 30.4), 9, 9)
    u.pool((22.8, y, 25.4), 5.4, 9)
    u.pool((32.4, y, 21), 7, 2.8)
    floor("grass", 25.8, 24.6, 37.6, 37.6, y + 0.03, 0.8, (0.75, 1.15, 0.6))
    for x, z in ((27.6, 26.6), (35.6, 26.4), (35.4, 35.6), (28, 35.4), (21.4, 11), (22, 16.6), (20.2, 35.6), (9, 22.4)):
        u.tree((x, y, z), dice.uniform(4.6, 6.2), 1.7, 560)
    for a, c in (((8, y, 37.4), (37, y, 37.4)), ((37.4, y, 37), (37.4, y, 8))):
        u.hedge(a, c, 0.8, 0.6)
    u.flyer(v(31.6, y + 0.1, 31), 0.7)
    lathe("slate", [(3.2, 0), (3.2, 0.12), (0, 0.12)], v(31.6, y, 31), 28, (1.6, 1.6, 1.6))
    lot.ring(v(31.6, y + 0.16, 31), 2.9, (0.6, 1, 0.9), count=28, power=8, width=0.08)
    for x, z in ((20.4, 29), (20.4, 31.2)):
        u.lounger((x, y, z), 1.57)
    u.parasol((20.2, y, 26.8))
    people(5, 19, 20, 26, 23, y, SHADES)
    b.sign(dict(at=(29, 2.4, 38.7), size=(4, 2, 1), side=True, wide=True, which=1, scroll=0))


def boat(at, long, along=X, sail=False):
    """A yacht at its mooring, bow first along the given way."""
    at = v(*at)
    over = X + Z - abs(along)
    plan = [(-0.5, 0.75), (0.0, 1.0), (0.28, 0.72), (0.5, 0.02)]
    half = long * 0.15
    for (x0, w0), (x1, w1) in zip(plan, plan[1:]):
        for s in (-1, 1):
            a, c = at + along * x0 * long + over * s * w0 * half, at + along * x1 * long + over * s * w1 * half
            points = [a * v(1, 1, 1) - over * s * w0 * half * 0.25, c - over * s * w1 * half * 0.25, c + UP * 1.1, a + UP * 1.1]
            for order in (1, -1):
                b.quad("steel", *points[::order], PEARL)
        a, c = at + along * x0 * long + UP * 1.05, at + along * x1 * long + UP * 1.05
        points = [a - over * w0 * half, a + over * w0 * half, c + over * w1 * half, c - over * w1 * half]
        for order in (1, -1):
            b.quad("deck", *points[::order])
    stern = at - along * long / 2 + UP * 0.5
    box("steel", over * half * 1.5 + abs(along) * 0.15 + UP * 1.1, stern, PEARL, cell=1)
    if sail:
        rod("steel", at + UP, at + UP * (long * 1.25), 0.12, (0.9, 0.9, 0.9), 6)
        rod("cloth", at + UP * 2.2, at - along * long * 0.42 + UP * 2.2, 0.3, (0.9, 0.88, 0.8), 6)
        for end in (0.48, -0.48):
            rod("steel", at + UP * long * 1.2, at + along * long * end + UP * 1.1, 0.03)
        return
    for i, (share, wide) in enumerate(((0.46, 1.3), (0.28, 1.0))):
        middle = at + along * (-0.08 * long) + UP * (1.75 + 1.25 * i)
        box("steel", abs(along) * long * share + over * half * wide + UP * 1.2, middle, PEARL, cell=1)
        box("light", abs(along) * long * share * 0.86 + over * (half * wide + 0.06) + UP * 0.45, middle + UP * 0.1, SOFT, glow=u.glow_of(SOFT, 5))


@skin("high")
def marina_club():
    """A private harbour with a club house. Nobody here has sailed."""
    x0, z0, x1, z1 = 20.6, 20.6, 38.2, 38.2
    for i in range(16):
        for j in range(16):
            x, z = x0 + (x1 - x0) * i / 16, z0 + (z1 - z0) * j / 16
            s, t = (x1 - x0) / 16, (z1 - z0) / 16
            b.quad("water", v(x, 0.24, z + t), v(x + s, 0.24, z + t), v(x + s, 0.24, z), v(x, 0.24, z), (0.05, 0.3, 0.36), glow=(0.03, 0.2, 0.24))
    for size, at in (((18.4, 0.6, 0.5), (29.4, 0.3, 38.4)), ((0.5, 0.6, 18.4), (38.4, 0.3, 29.4))):
        box("stone", size, at, cell=1)
    for x in (24.4, 33.2):
        box("deck", (1.3, 0.2, 14), (x, 0.75, 27.8), cell=1)
        for z in (22, 25, 28, 31, 34):
            box("light", (0.16, 0.3, 0.16), (x + 0.5, 1.0, z), SOFT, glow=u.glow_of(SOFT, 30))
    for x, z, long, sail in ((28.9, 24, 7.2, False), (28.7, 28.2, 6.6, True), (28.8, 32.4, 7.2, False), (35.8, 25, 4.6, True), (35.8, 31, 4.6, False)):
        boat((x, 0.4, z), long, X, sail)
    boat((29, 0.4, 36.2), 9, X)
    fence((21, 0.6, 38.5), (38.4, 0.6, 38.5), 1, CHARCOAL, 0.6)
    fence((38.5, 0.6, 38.4), (38.5, 0.6, 21), 1, CHARCOAL, 0.6)
    # The club: long decks that look over the water.
    for wide, deep, at, floors in ((12, 30, (13.2, 0, 22), 3), (18, 11, (28.4, 0, 13), 2)):
        at = v(*at)
        for level in range(floors):
            w, d = wide - level * 2.4, deep - level * 2.4
            middle = at + v(-level * 1.2, 3.8 * level, -level * 1.2)
            for corner, along, out, long in lot.faces(w - 1.6, d - 1.6, middle):
                u.lobby(corner, along, out, long, level == 0, 3.7)
            u.slab(middle + UP * 3.8, w + 0.4, d + 0.4, 0.3, "deck")
            lot.edges(w + 0.4, d + 0.4, middle + UP * 3.62, SOFT, 12)
            u.rail(middle + v(-w / 2, 3.8, d / 2), middle + v(w / 2, 3.8, d / 2))
            u.rail(middle + v(w / 2, 3.8, d / 2), middle + v(w / 2, 3.8, -d / 2))
            for _ in range(4):
                u.parasol(middle + v(w / 2 - 0.9, 3.8, dice.uniform(-0.4, 0.4) * d))
    # A light tower that no ship needs.
    top = v(10.4, 11.4, 12)
    lathe("stone", [(2.4, 0), (2.0, 8), (1.8, 14)], top, 20)
    lathe("steel", [(2.5, 14), (2.5, 14.3), (0, 14.3)], top, 20, BRONZE)
    lot.globe("light", top + UP * 15.6, 1.2, SOFT, u.glow_of(SOFT, 9))
    lot.halo(top + UP * 15.6, 12, 12, SOFT, 0.12)
    lathe("steel", [(1.9, 17), (0, 18.6)], top, 20, BRONZE)
    b.sign(dict(at=(19.3, 6.2, 31), size=(5, 2.5, 1), side=False, wide=True, which=2, scroll=0))
    people(12, 20, 20.2, 37, 20.8, umbrellas=SHADES)


@skin("high")
def park_hotel():
    """A long hotel that carries the only park for miles."""
    suite = look(**(SUITE | dict(mat="stone", bay=2.6, opening=(0.74, 2.3), depth=0.4, lit=0.7, bands=True)))
    # The main wing runs along the back, the other one towards the street.
    for wide, deep, x, z, floors in ((30.6, 12.4, 22.8, 13.2, 7), (12.4, 19, 13.7, 28.9, 4)):
        for corner, along, out, long in lot.faces(wide, deep, (x, 0, z)):
            u.lobby(corner, along, out, long, True, 5.4)
        at = v(x, 5.4, z)
        tower(at, (wide, deep), floors, suite, False)
        for corner, along, out, long in lot.faces(wide, deep, at):
            for i in range(1, floors):
                if i % 2 == 0:
                    box("stone", abs(along) * long + abs(out) * 0.7 + UP * 0.25, corner + along * long / 2 + UP * 3 * i, cell=1)
                    u.strip(corner + along * long / 2 + UP * (3 * i - 0.17) + out * 0.28, along, long, 8)
        roof = at + UP * (3 * floors + 0.3)
        u.slab(roof, wide + 1.6, deep + 1.6, 0.6, "grass")
        lot.edges(wide + 1.6, deep + 1.6, roof - UP * 0.4, SOFT, 14)
        for corner, along, out, long in lot.faces(wide + 1.2, deep + 1.2, roof):
            u.rail(corner, corner + along * long)
        for _ in range(int(wide * deep / 22)):
            spot = roof + v(dice.uniform(-0.45, 0.45) * wide, 0, dice.uniform(-0.42, 0.42) * deep)
            u.tree(spot, dice.uniform(3.4, 5.6), dice.uniform(1.2, 1.9), 380)
        along = X if wide > deep else Z
        for s in (-1, 1):
            a = roof + UP * 0.04
            size = abs(along) * max(wide, deep) * 0.9 + (X + Z - along) * 1.3 + UP * 0.05
            box("flagstone", size, a + (X + Z - along) * s * 2.2, cell=1)
        people(5, roof[0] - 4, roof[2] - 3, roof[0] + 5, roof[2] + 4, roof[1] + 0.1, SHADES)
    # The drive, a fountain and the canopy over the doors.
    middle = v(30, Y, 30)
    floor("flagstone", 20.4, 20, 38.6, 38.6, Y + 0.02, 1, (0.8, 0.8, 0.8))
    lathe("stone", [(3.4, 0), (3.4, 0.6), (3.0, 0.6), (3.0, 0.4)], middle, 32)
    for i in range(32):
        s, t = math.tau * i / 32, math.tau * (i + 1) / 32
        points = [middle + v(r * math.cos(k), 0.45, r * math.sin(k)) for r, k in ((0, t), (3, t), (3, s), (0, s))]
        b.quad("water", *points, u.POOL, glow=u.glow_of(u.POOL, 1.6))
    lathe("stone", [(0.5, 0.3), (0.3, 1.4), (1.5, 1.7), (1.5, 1.85), (0.2, 1.8), (0.15, 2.8), (0.7, 3), (0, 3.05)], middle, 20)
    box("steel", (10, 0.4, 5), (29, 4.6, 21.9), BRONZE, cell=1)
    line((24, 4.4, 24.4), (34, 4.4, 24.4), power=40)
    for x in (24.6, 33.4):
        rod("steel", (x, Y, 24), (x, 4.5, 24), 0.25, BRONZE, 10)
    for i, (x, z, along_x) in enumerate(((27, 25.6, True), (32.4, 25.6, True), (35.6, 30, False), (24.2, 32, False))):
        b.car(v(x, Y, z), along_x, 1, (0.09, 0.09, 0.1) if i % 3 else PEARL)
    for x, z in ((21.6, 37.2), (26, 37.4), (34, 37.4), (37.4, 34), (37.4, 26), (37.2, 37.2)):
        u.tree((x, Y, z), 5.4, 1.5, 460)
    u.hedge((21.4, Y, 38.4), (38.2, Y, 38.4), 0.7, 0.5)
    u.hedge((38.4, Y, 38.2), (38.4, Y, 22), 0.7, 0.5)
    p.neon("EVERNOON", (30, 22.6, 20.3), True, SOFT, 1.7, False, False)
    lot.halo((29, 23, 20.4), 18, 8, SOFT)
    b.sign(dict(at=(20.4, 11, 30), size=(2.4, 9.6, 1), side=False, wide=False, which=3, scroll=0.05))
    people(8, 24, 25, 36, 36, umbrellas=SHADES)
