"""Low: flats over a covered market, on the lot listed in plan.json. Writes low.bin.

Run: python art/samples/gritty_block/low.py [samples]
"""

import json

import numpy as np
import parts as p
from block import (
    FOLDER, UMBRELLAS, UP, X, Z, cable, car, dice, dumpster, fire_escape, lamp, look, market, person, pole, rod,
    roof_clutter, rubbish, sheet, shops, sign, streets, tank, tower,
)  # fmt: skip


def build():
    neon = {4: [("EAT", (1.0, 0.42, 0.1))], 6: [("VANTREL", (0.75, 0.85, 1.0)), ("EVERWIRE", (0.1, 1.0, 0.35))]}
    plan = json.loads((FOLDER / "plan.json").read_text())
    inside = [item for item in plan if 6 < item["at"][0] < 40 and 6 < item["at"][2] < 41]
    streets()
    # The flats on the left.
    at = np.array([15.0, 0, 31.0])
    flats = look()
    for along, out, corner in ((X, Z, (-7.2, 0, 7.2)), (-Z, X, (7.2, 0, 7.2))):
        shops(at + corner, along, out, 14.4)
    sheet("roof", at + (-7.2, 4.5, 7.2), at + (7.2, 4.5, 7.2), at + (7.2, 4.5, -7.2), at + (-7.2, 4.5, -7.2), 2)
    tower(at + UP * 4.5, (14, 14), 7, flats)
    fire_escape(at + (0.4, 4.5, 7.0), X, Z, 7)
    roof_clutter(at + UP * 25.5, 14, 14, 13, (-3.2, -2.7, 3.6))
    # The office tower at the back.
    at = np.array([15.0, 0, 15.0])
    offices = look(
        mat="concrete", tint=(0.92, 0.92, 0.9), bay=3.0, opening=(0.86, 1.75), sill=0.7, depth=0.42,
        lit=0.55, ledges=False, bands=True, boarded=0.04, parts=3,
    )  # fmt: skip
    for along, out, corner in ((X, Z, (-6.2, 0, 7.2)), (-Z, X, (6.2, 0, 7.2))):
        shops(at + corner, along, out, 12.4 if along[0] else 14.4)
    tower(at + UP * 4.5, (12, 14), 5, offices)
    tower(at + UP * 19.5, (10, 12), 3, offices)
    roof_clutter(at + UP * 28.5, 10, 12, 11, (-2, -2.2, 3.6))
    # The low flats on the right.
    at = np.array([31.0, 0, 15.0])
    low_flats = look(mat="plaster", tint=(0.72, 0.7, 0.56), opening=(0.54, 1.55), boarded=0.1)
    for along, out, corner in ((X, Z, (-7.2, 0, 6.2)), (-Z, X, (7.2, 0, 6.2))):
        shops(at + corner, along, out, 14.4 if along[0] else 12.4)
    sheet("roof", at + (-7.2, 4.5, 6.2), at + (7.2, 4.5, 6.2), at + (7.2, 4.5, -6.2), at + (-7.2, 4.5, -6.2), 2)
    tower(at + UP * 4.5, (14, 12), 4, low_flats)
    roof_clutter(at + UP * 16.5, 14, 12, 14)
    for item in inside:
        if item["kind"] == "sign":
            sign(item)
            if item["at"][1] > 30:
                foot = np.array(item["at"])
                for z in (-3.5, 0, 3.5):
                    top = foot + (-0.5, 0, z)
                    rod("metal", top + (0, -4.5, 0), top + UP * 2, 0.18, (0.4, 0.32, 0.28))
                    rod("metal", top + (-2.6, -4.5, 0), top + UP, 0.12, (0.4, 0.32, 0.28))
        elif item["kind"] == "blade":
            words, color = neon[item["count"]].pop()
            p.neon(words, item["at"], item["side"], color, item["count"] * 1.05 / len(words), dead=0.12)
        elif item["kind"] == "tank":
            tank(np.array(item["at"]))
        elif item["kind"] == "market":
            market(np.array(item["at"]) + UP * 0.17)
    for spot, out in (((39, 0.17, 27), X), ((39, 0.17, 10), X), ((9.5, 0.17, 39), Z), ((25.5, 0.17, 39), Z)):
        lamp(np.array(spot), np.array(out))
    ends = [pole(np.array(spot) + 0.0) for spot in ((38.6, 0.17, -14), (38.6, 0.17, 16.5), (38.4, 0.17, 38.2), (38.4, 0, 60))]
    for a, b in zip(ends, ends[1:]):
        for one, two in zip(a, b):
            cable(one, two, 0.9, 0.05, 12)
    for goal in ((24, 9.5, 24), (22.2, 12, 36), (31, 12.4, 21.2)):
        cable(ends[2][1], goal, 1.0, 0.045, 10)
    for spot, along_x, way, tint, van in (
        ((12, 0, 41.6), True, 1, (0.55, 0.42, 0.2), False), ((17.8, 0, 41.5), True, 1, (0.4, 0.16, 0.13), False),
        ((29.5, 0, 44.2), True, 1, (0.5, 0.5, 0.48), True), ((21, 0, 49.6), True, -1, (0.22, 0.27, 0.3), False),
        ((41.6, 0, 20), False, 1, (0.33, 0.34, 0.33), False), ((44.3, 0, 30.5), False, 1, (0.5, 0.36, 0.18), False),
        ((49.4, 0, 12), False, -1, (0.3, 0.15, 0.12), False), ((3.2, 0, 47.6), True, -1, (0.5, 0.48, 0.42), False),
    ):  # fmt: skip
        car(np.array(spot, dtype=float), along_x, way, tint, van)
    for _ in range(26):
        if dice.random() < 0.6:
            spot = (dice.uniform(7.5, 39), 0.17, dice.uniform(38.4, 39.3))
        else:
            spot = (dice.uniform(38.4, 39.3), 0.17, dice.uniform(8, 38))
        person(np.array(spot), dice.choice(UMBRELLAS))
    for x in (30, 31.4, 33):
        person(np.array([x, 0.0, dice.uniform(40.5, 43)]) + X * 8, dice.choice(UMBRELLAS))
    dumpster(np.array([22.9, 0.17, 26.2]), 1.57)
    dumpster(np.array([25.4, 0.17, 22.6]), 0.05)
    for spot in ((8, 38.8), (20.6, 38.9), (38.9, 22.3), (36.5, 22.0), (23.4, 37), (38.9, 12.5)):
        rubbish(np.array([spot[0], 0.17, spot[1]]), dice.randint(4, 8))


p.run("low", build, {}, 4)
