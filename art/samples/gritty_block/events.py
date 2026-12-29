"""Builds the vehicles and people of one street event, for the crossing in front of a sample block.

Run: python art/samples/gritty_block/events.py police|ambulance|fire [light samples per point]
Writes <event>.bin. The game adds the flashing lights, the flames, the smoke and the water.
"""

import sys

import block as b
import lot
from block import COLD, UP, WARM, Z, box, car, dice, lathe, rod
from lot import glow_of, line, v

RED, BLUE = (1.0, 0.05, 0.03), (0.08, 0.25, 1.0)
WHITE, NAVY, ENGINE = (0.95, 0.95, 0.92), (0.09, 0.12, 0.22), (0.62, 0.05, 0.03)


def light_bar(at, along_x):
    """The game flashes these by drawing a glow over them."""
    for s, color in ((-0.45, RED), (0.45, BLUE)):
        shift = v(0, 0, s) if along_x else v(s, 0, 0)
        box("light", (0.4, 0.2, 0.4), v(*at) + shift, color, glow=glow_of(color, 7))


def cone(at):
    lathe("cloth", [(0.24, 0), (0.24, 0.05), (0.14, 0.07), (0.03, 0.6), (0, 0.61)], v(*at), 8, (1.0, 0.35, 0.05))


def police():
    """Two patrol cars have boxed in a van, and nobody is in a hurry."""
    car(v(43.6, 0, 43.2), True, 1, (0.5, 0.42, 0.3), True)
    car(v(48.8, 0, 44.4), False, 1, NAVY)
    light_bar((48.8, 1.55, 44.2), False)
    car(v(43.2, 0, 47.4), True, 1, NAVY)
    light_bar((43.0, 1.55, 47.4), True)
    for spot in ((45.2, 0, 45.4), (46.4, 0, 45.2), (42.6, 0, 45.5)):
        b.person(v(*spot))
    # The driver, hands on the hood.
    b.person(v(46.6, 0, 43.0))
    for i in range(5):
        cone((40.6 + i * 0.2, 0, 41.4 + i * 1.6))


def ambulance():
    """The doors are open. They leave once someone finds a payment card."""
    at = v(43.8, 0, 44.6)
    car(at, True, -1, WHITE, True)
    box("steel", (3.0, 0.5, 1.9), at + v(0.6, 2.3, 0), WHITE, cell=0.9)
    light_bar(at + v(-0.6, 2.65, 0), True)
    for s in (-1, 1):
        box("light", (1.5, 0.2, 0.03), at + v(0.6, 1.75, s * 0.96), (0.1, 0.9, 0.7), glow=glow_of((0.1, 0.9, 0.7), 3))
        box("steel", (0.8, 1.6, 0.06), at + v(2.9, 1.3, s * 0.95), WHITE, s * 0.25)
    box("light", (0.05, 1.2, 1.3), at + v(2.56, 1.4, 0), COLD, glow=glow_of(COLD, 10))
    # The stretcher, with the paperwork going on around it.
    bed = v(48.6, 0, 44.6)
    for x in (-0.7, 0.7):
        for z in (-0.25, 0.25):
            rod("steel", bed + v(x, 0, z), bed + v(x, 0.8, z), 0.05)
    box("steel", (2.0, 0.1, 0.65), bed + UP * 0.82, (0.7, 0.7, 0.7))
    box("cloth", (1.7, 0.24, 0.5), bed + UP * 0.98, (0.75, 0.85, 0.85))
    lathe("cloth", [(0.05, 0), (0.13, 0.1), (0.05, 0.24)], bed + v(-0.85, 0.95, 0), 7, (0.75, 0.5, 0.38))
    for spot, cover in (((47.8, 0, 45.9), None), ((49.2, 0, 45.8), None), ((49.8, 0, 43.8), (0.45, 0.1, 0.08)), ((48.2, 0, 43.4), None)):
        b.person(v(*spot), cover)
    line((47.95, 1.15, 45.6), (48.1, 1.25, 45.6), (0.4, 0.7, 1.0), 20, 0.12)


def fire():
    """A fire truck sprays water on the flats while the neighbours watch."""
    at = v(43.6, 0, 44.0)
    box("steel", (2.3, 1.9, 2.3), at + v(-2.9, 1.45, 0), ENGINE, cell=0.9)
    box("steel", (5.4, 2.2, 2.3), at + v(1.05, 1.6, 0), ENGINE, cell=0.9)
    box("steel", (7.9, 0.24, 2.36), at + v(-0.1, 0.85, 0), WHITE, cell=1.2)
    box("steel", (0.1, 0.8, 2.0), at + v(-4.07, 1.8, 0), (0.03, 0.03, 0.04))
    for s in (-1, 1):
        box("steel", (1.1, 0.7, 0.06), at + v(-2.9, 1.8, s * 1.16), (0.03, 0.03, 0.04))
        for i in range(3):
            box("steel", (1.4, 1.1, 0.05), at + v(-0.6 + i * 1.65, 1.8, s * 1.17), (0.7, 0.7, 0.7))
        for x in (-2.8, 1.0, 2.6):
            hub = at + v(x, 0.5, s * 1.0)
            rod("metal", hub - Z * 0.2, hub + Z * 0.2, 1.0, (0.05, 0.05, 0.05), 12)
        rod("steel", at + v(-1.6, 3.1, s * 0.35), at + v(4.0, 3.5, s * 0.35), 0.1, (0.85, 0.85, 0.85))
        box("light", (0.06, 0.2, 0.4), at + v(-4.1, 1.05, s * 0.8), WARM, glow=glow_of(WARM, 24))
    for i in range(13):
        x = -1.6 + 5.6 * i / 12
        y = 3.1 + 0.4 * i / 12
        rod("steel", at + v(x, y, -0.35), at + v(x, y, 0.35), 0.06, (0.85, 0.85, 0.85))
    light_bar(at + v(-2.9, 2.55, 0), True)
    b.person(at + v(-1.2, 2.75, 0))
    for spot in ((46.6, 0, 42.2), (47.8, 0, 45.6), (45.4, 0, 46.2)):
        b.person(v(*spot))
    for _ in range(12):
        b.person(v(dice.uniform(40.3, 45.0), 0, dice.uniform(39.9, 41.6)), dice.choice(b.UMBRELLAS))


EVENTS = {"police": police, "ambulance": ambulance, "fire": fire}

if __name__ == "__main__":
    name = sys.argv[1]
    b.swaps.update(lot.WALL_KINDS)
    dice.seed(5)
    EVENTS[name]()
    b.write(*b.bake(int(sys.argv[2]) if len(sys.argv) > 2 else 128), name)
