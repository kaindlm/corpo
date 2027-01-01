"""Makes one image of ads for each income level and company: four tall ads that scroll and four wide ones.

Run: python art/samples/gritty_block/ads.py [level ...]
The companies and their lines come from docs/world.md. The same company says different things in
different areas.
"""

import importlib.util
import sys
from pathlib import Path

FOLDER = Path(__file__).resolve().parent
INK, PAPER, WHITE = (0.006, 0.006, 0.009), (0.8, 0.74, 0.62), (0.92, 0.92, 0.9)

# company: background, main lettering, second color
COLORS = {
    "GRISTWELL": ((0.85, 0.16, 0.01), (1.0, 0.86, 0.6), (0.12, 0.02, 0.005)),
    "VANTREL": (INK, WHITE, (0.3, 0.32, 0.34)),
    "BETTERKIN": ((0.85, 0.03, 0.24), WHITE, (0.1, 0.0, 0.03)),
    "CORVANE": ((0.05, 0.05, 0.055), (0.8, 0.82, 0.85), (1.0, 0.1, 0.04)),
    "SOFTGLOVE": ((0.01, 0.07, 0.42), WHITE, (0.3, 0.6, 1.0)),
    "EVERWIRE": ((0.005, 0.03, 0.012), (0.12, 0.85, 0.25), (0.02, 0.2, 0.06)),
    "TOLERABLE": ((0.0, 0.32, 0.27), WHITE, (0.5, 0.95, 0.8)),
    "UNLIKELY": (PAPER, (0.01, 0.025, 0.11), (0.45, 0.05, 0.03)),
    "PROBABLE": ((0.13, 0.03, 0.4), (0.86, 0.75, 1.0), (1.0, 0.75, 0.1)),
    "AUTOPLAY": ((1.0, 0.55, 0.0), INK, (0.7, 0.0, 0.25)),
    "LAGOON": ((0.0, 0.3, 0.55), WHITE, (0.2, 0.95, 0.85)),
    "NINTH BRIDGE": ((0.03, 0.03, 0.035), (1.0, 0.5, 0.06), (0.4, 0.42, 0.45)),
    "EVERNOON": ((1.0, 0.62, 0.12), (0.2, 0.06, 0.0), (1.0, 0.92, 0.7)),
    "EDELMARK": ((0.72, 0.78, 0.72), (0.03, 0.16, 0.1), (0.25, 0.45, 0.33)),
    "GOODNIGHT": ((0.012, 0.018, 0.07), (0.92, 0.78, 0.5), (0.4, 0.45, 0.65)),
    "TRES SOMBRAS": ((0.035, 0.022, 0.016), (0.85, 0.33, 0.12), (0.5, 0.45, 0.4)),
}  # fmt: skip

# level: four tall ads, then four wide ones. A line that starts with + uses the second color.
LEVELS = {
    "high": (
        [("EVERNOON", "DAYLIGHT / BY / +SUBSCRIPTION"), ("EDELMARK", "NATURE / HAD ITS / TURN"),
         ("VANTREL", "IT / ALREADY / KNOWS"), ("GOODNIGHT", "SLEEP / WE'LL / WATCH")],
        [("TOLERABLE", "YOUR DOCTOR / IS WAITING"), ("SOFTGLOVE", "WE NEVER / LEFT"),
         ("UNLIKELY", "SETTLED / BY BREAKFAST"), ("EVERWIRE", "TOTAL / SILENCE")],
    ),
    "high_middle": (
        [("BETTERKIN", "YOU / REVISED"), ("VANTREL", "IT / ALREADY / KNOWS"),
         ("AUTOPLAY", "STILL / WATCHING? / +YES"), ("CORVANE", "DOORS / SOLD / +SEPARATELY")],
        [("GRISTWELL", "GROWN / NEAR YOU"), ("LAGOON", "YOU'RE ON / +IN FIVE"),
         ("UNLIKELY", "IT WON'T HAPPEN TO YOU / +WE CHECKED"), ("TOLERABLE", "WELL ENOUGH / TO WORK")],
    ),
    "middle": (
        [("GRISTWELL", "NOW / WITH / FOOD"), ("EVERWIRE", "SILENCE / FROM / $4 / AN HOUR"),
         ("NINTH BRIDGE", "YOUR / +REPLACEMENT / IS / FRIENDLY"), ("AUTOPLAY", "STILL / WATCHING? / +YES")],
        [("TOLERABLE", "WELL ENOUGH / TO WORK"), ("CORVANE", "DOORS / +SOLD SEPARATELY"),
         ("UNLIKELY", "IT WON'T HAPPEN TO YOU / +WE CHECKED"), ("PROBABLE", "SIDE EFFECTS / +ARE FINDINGS")],
    ),
    "low_middle": (
        [("SOFTGLOVE", "FIRM / WHEN / BILLED"), ("BETTERKIN", "GROW / NOW / PAY / FOREVER"),
         ("GRISTWELL", "NOW / WITH / FOOD"), ("EVERWIRE", "SILENCE / FROM / $4 / AN HOUR")],
        [("AUTOPLAY", "STILL WATCHING? / +YES"), ("NINTH BRIDGE", "YOUR REPLACEMENT / IS FRIENDLY"),
         ("CORVANE", "NO DOORS / +NO DEPOSIT"), ("PROBABLE", "VOLUNTEERS / +PAID IN SNACKS")],
    ),
    "low": (
        [("NINTH BRIDGE", "SLEEP / LESS / +OWE / +LESS"), ("BETTERKIN", "RENT / YOUR / LUNGS / BACK"),
         ("EVERWIRE", "SILENCE / FROM / $4 / AN HOUR"), ("LAGOON", "YOU'RE / ON IN / +FIVE")],
        [("SOFTGLOVE", "FIRM / WHEN BILLED"), ("GRISTWELL", "NOW / WITH FOOD"),
         ("AUTOPLAY", "STILL WATCHING? / +YES"), ("TOLERABLE", "WE CARE* / +*TERMS APPLY")],
    ),
    "slums": (
        [("SOFTGLOVE", "WE / KNOW / IT WAS / YOU"), ("TRES SOMBRAS", "THE / GROUND / WAS IN / THE WAY"),
         ("GRISTWELL", "CHEW / TWICE"), ("EVERWIRE", "WATCH / 9 ADS / TO CALL / FOR HELP")],
        [("UNLIKELY", "BURIAL / +INCLUDED*"), ("TOLERABLE", "YOU ARE NUMBER / 40,212"),
         ("GOODNIGHT", "SLEEP / WE'LL WATCH"), ("EVERNOON", "DAYLIGHT / BY SUBSCRIPTION")],
    ),
}  # fmt: skip

# What each company shows on its own building: two tall ads that scroll and one wide ad.
COMPANIES = {
    "gristwell": ("GRISTWELL", "NOW / WITH / FOOD", "GROWN / FOR / YOU", "TWO FOR ONE / +ONE IS FOOD"),
    "vantrel": ("VANTREL", "IT / ALREADY / KNOWS", "SAY / +NOTHING", "IT ALREADY / KNOWS"),
    "betterkin": ("BETTERKIN", "YOU / REVISED", "GROW / NOW / PAY / FOREVER", "YOU / REVISED"),
    "corvane": ("CORVANE", "DOORS / SOLD / +SEPARATELY", "NO / DOORS / +NO / +DEPOSIT", "DOORS / +SOLD SEPARATELY"),
    "softglove": ("SOFTGLOVE", "FIRM / WHEN / BILLED", "WE / NEVER / LEFT", "FIRM / WHEN BILLED"),
    "everwire": ("EVERWIRE", "SILENCE / FROM / $4 / AN HOUR", "TOTAL / SILENCE", "SILENCE / FROM $4 AN HOUR"),
    "tolerable": ("TOLERABLE", "WELL / ENOUGH / +TO / WORK", "FEEL / FINE / +OR BE / FINED", "WELL ENOUGH / TO WORK"),
    "unlikely": ("UNLIKELY", "IT / WON'T / HAPPEN / TO YOU", "+WE / +CHECKED", "IT WON'T HAPPEN TO YOU / +WE CHECKED"),
    "probable": ("PROBABLE", "SIDE / EFFECTS / +ARE / +FINDINGS", "VOLUNTEERS / +PAID IN / +SNACKS", "SIDE EFFECTS / +ARE FINDINGS"),
    "autoplay": ("AUTOPLAY", "STILL / WATCHING? / +YES", "NEXT / EPISODE / +NOW", "STILL WATCHING? / +YES"),
    "lagoon": ("LAGOON", "YOU'RE / ON IN / +FIVE", "SMILE / +YOU'RE / +CONTENT", "YOU'RE ON / +IN FIVE"),
    "ninth_bridge": ("NINTH BRIDGE", "YOUR / +REPLACEMENT / IS / FRIENDLY", "SLEEP / LESS / +OWE / +LESS", "YOUR REPLACEMENT / IS FRIENDLY"),
    "evernoon": ("EVERNOON", "DAYLIGHT / BY / +SUBSCRIPTION", "NIGHT / IS A / +CHOICE", "DAYLIGHT / BY SUBSCRIPTION"),
    "edelmark": ("EDELMARK", "NATURE / HAD ITS / TURN", "NATURE / HAD ITS / TURN", "NATURE / HAD ITS TURN"),
    "goodnight": ("GOODNIGHT", "SLEEP / WE'LL / WATCH", "SLEEP / WE'LL / WATCH", "SLEEP / WE'LL WATCH"),
    "tres_sombras": ("TRES SOMBRAS", "THE / GROUND / WAS IN / THE WAY", "WE / LEFT / YOU THE / +HOLE", "THE GROUND / WAS IN THE WAY"),
}  # fmt: skip


def ads_for(name):
    """Four tall ads and four wide ones. A company fills the places it does not need with its first."""
    if name in LEVELS:
        return LEVELS[name]
    company, first, second, wide_line = COMPANIES[name]
    others = [("AUTOPLAY", "PRESS PLAY / +WE ALREADY DID"), ("LAGOON", "YOU'RE ON / +IN FIVE"),
              ("GRISTWELL", "NOW / WITH FOOD")] if name == "autoplay" else [(company, wide_line)] * 3  # fmt: skip
    return [(company, first), (company, second)] * 2, [(company, wide_line), *others]


def lines_of(line):
    return [(part.strip().lstrip("+"), part.strip().startswith("+")) for part in line.split(" / ")]


def tall(company, line):
    back, main, second = COLORS[company]
    found, y = [], 3.75
    for words, other in lines_of(line):
        height = max(0.3, min(0.85, 3.3 / len(words)))
        y -= height / 2
        found.append((words, y, height, second if other else main))
        y -= height / 2 + 0.24
    foot = tuple(c * 0.35 for c in back) if sum(back) > 0.15 else tuple(c * 1.6 + 0.01 for c in back)
    name = main if sum(main) > 0.6 else back
    parts = company.split()
    for i, word in enumerate(parts):
        found.append((word, -2.5 - (i - (len(parts) - 1) / 2) * 0.42, 0.27, name))
    return back, foot, found


def wide(company, line):
    back, main, second = COLORS[company]
    words = lines_of(line)
    heights = [min(0.62, 5.2 / len(text)) for text, _ in words]
    y, found = 0.78, []
    for (text, other), height in zip(words, heights):
        y -= height / 2
        found.append((text, y, height, second if other else main))
        y -= height / 2 + 0.13
    found.append((company, -0.78, 0.15, main))
    return back, found


def light(level):
    """How strongly each ad lights the walls near it, for the light that block.py works out."""
    talls, wides = ads_for(level)
    found = {}
    for shape, items in (("tall", talls), ("wide", wides)):
        for i, (company, _) in enumerate(items):
            back, main, _ = COLORS[company]
            found[(shape, i)] = tuple(0.02 + 0.6 * a + 0.12 * c for a, c in zip(back, main))
    return found


def draw(level):
    spec = importlib.util.spec_from_file_location("city_ads", FOLDER.parent / "city_look/build.py")
    city = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(city)
    talls, wides = ads_for(level)
    city.TALL = [tall(*item) for item in talls]
    city.WIDE = [wide(*item) for item in wides]
    city.FOLDER = FOLDER / "textures"
    city.ads()
    (city.FOLDER / "ads.png").rename(city.FOLDER / f"{level}_ads.png")


if __name__ == "__main__":
    for name in sys.argv[1:] or [*LEVELS, *COMPANIES]:
        draw(name)
