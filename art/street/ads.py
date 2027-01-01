"""Draws the ads on the buildings of the game: three images for each income level, two for each corp
and one for each main building, so that the same ad rarely shows twice in one view.

Run: python3 art/street/ads.py [name ...]     It needs Pillow.
Each image holds four tall ads on the left, which scroll, and four wide ones on the right. Every
company has a picture of its own, and there are several layouts. The companies and their voice come
from docs/world.md: polite and quiet where people are rich, loud and threatening where they aren't.
"""

import importlib.util
import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
TARGET = ROOT / "assets/city/ads"
HEAVY = ROOT / "assets/fonts/chakra_petch_bold.ttf"
PLAIN = ROOT / "assets/fonts/ibm_plex_sans_condensed_semibold.ttf"
TALL, WIDE = (256, 2048), (1024, 512)
LEVELS = ["high", "high_middle", "middle", "low_middle", "low", "slums"]
CORPS = {"lagoon": "LAGOON", "ninth_bridge": "NINTH BRIDGE"}
# The main buildings of the game that carry ads of their own company.
BUILDINGS = {"tolerable": "TOLERABLE", "autoplay": "AUTOPLAY", "softglove": "SOFTGLOVE"}

spec = importlib.util.spec_from_file_location("old", ROOT / "art/samples/gritty_block/ads.py")
old = importlib.util.module_from_spec(spec)
spec.loader.exec_module(old)

# For each company: lines for the rich, for those in the middle and for the poor. The corp means
# every word. It never winks: it is proud of things nobody should be proud of.
LINES = {
    "GRISTWELL": (["ONE COW. SHARED.", "CHEWED FOR YOU", "TASTES LIKE OWNERSHIP"],
                  ["NOW WITH FOOD", "97% LEGALLY CHEESE", "MEAT, EMOTIONALLY"],
                  ["IT STOPPED MOVING", "YESTERDAY'S SOUP TOMORROW", "LICK THE WRAPPER: FREE"]),
    "VANTREL": (["IT ALREADY TOLD YOUR WIFE", "SAY NOTHING. IT HEARD."],
                ["IT KNOWS WHAT YOU SEARCHED", "YOUR TOASTER MISSES YOU", "NOW WITH MORE MICROPHONES"],
                ["CRACKED AT NO EXTRA COST", "ONLY EXPLODED ONCE", "WE FIX WHAT WE BROKE"]),
    "BETTERKIN": (["YOUR BABY, BUT TALLER", "AGE IS FOR STAFF", "A SECOND SPINE, FOR WEEKENDS"],
                  ["NEW KNEES FRIDAY", "YOUR FACE HAS AN UPDATE", "THUMBS: WHY STOP AT TWO?"],
                  ["RENT YOUR LUNGS BACK", "MISS A PAYMENT MISS A KIDNEY", "PRE-OWNED EYES, LOW MILEAGE"]),
    "CORVANE": (["PEDESTRIANS SOLD SEPARATELY", "IT BRAKES FOR SHAREHOLDERS"],
                ["DOORS SOLD SEPARATELY", "BRAKES: NOW STANDARD", "ONLY SLIGHTLY RECALLED"],
                ["SLEEPS FIVE", "NO DOORS NO DEPOSIT", "HORN WORKS. PRAY."]),
    "SOFTGLOVE": (["WE TACKLED YOUR NEIGHBOR", "VIOLENCE, BY APPOINTMENT"],
                  ["FIRM WHEN BILLED", "A HUG YOU CAN'T LEAVE", "YOUR SAFE WORD IS INVOICE"],
                  ["WE KNOW IT WAS YOU", "SMILE. BOTH CAMERAS.", "RUNNING IS EXTRA"]),
    "EVERWIRE": (["NO ADS BUT THIS ONE", "TOTAL SILENCE, $900"],
                 ["SILENCE FROM $4 AN HOUR", "ONE BAR IS PLENTY", "CANCEL ANY TIME. TRY IT."],
                 ["WATCH 9 ADS TO CALL FOR HELP", "HOLD MUSIC: NOW A GENRE", "BUFFERING IS EXERCISE"]),
    "TOLERABLE": (["DEATH IS FOR OTHER PEOPLE", "YOUR DOCTOR SLEEPS HERE", "WE KEPT YOUR OLD HEART"],
                  ["WELL ENOUGH TO WORK", "FEEL FINE OR BE FINED", "LAUGHTER: $85 A DOSE"],
                  ["YOU ARE NUMBER 40,212", "WALK IT OFF. THAT'S $40.", "HAVE YOU TRIED NOT COUGHING?"]),
    "UNLIKELY": (["SETTLED BY BREAKFAST", "WE INSURED YOUR BUTLER'S KNEES"],
                 ["IT WON'T HAPPEN TO YOU", "FIRE? DEFINE FIRE.", "ACTS OF GOD: HIS PROBLEM"],
                 ["BURIAL INCLUDED*", "CLAIM DENIED. HAVE A DAY.", "HAVE YOU TRIED BEING LUCKIER?"]),
    "PROBABLE": (["WE FOUND SOMETHING. IT SPEAKS.", "ETHICS PENDING SINCE MAY"],
                 ["SIDE EFFECTS ARE FINDINGS", "NOW 60% SURE", "THE MICE LOVED IT"],
                 ["VOLUNTEERS PAID IN SNACKS", "IT'S MEANT TO GLOW", "THE TAIL IS TEMPORARY"]),
    "AUTOPLAY": (["YOUR DIVORCE: THE MUSICAL", "YOU WERE IN IT"],
                 ["STILL WATCHING? YES.", "SEASON 41: THEY'RE TIRED", "THE BOOK WAS AN AD"],
                 ["BLINK AND PAY", "CRY NOW. ADS IN FIVE.", "SKIP AD? SKIP RENT."]),
    "LAGOON": (["ALL THE NEWS WE OWN", "ASKED. ANSWERED. AIRED."],
               ["THE ONLY CHANNEL YOU NEED", "SMILE, YOU'RE CONTENT", "YOU'RE ON IN FIVE"],
               ["YOUR SECRETS, LIVE AT NINE", "GO VIRAL OR GO HOME", "YOUR MOTHER SUBSCRIBED"]),
    "NINTH BRIDGE": (["IT LAUGHS AT YOUR JOKES", "NEVER ASKS FOR A RAISE"],
                     ["YOUR REPLACEMENT IS FRIENDLY", "IT LIKES MONDAYS", "TRAIN IT. THEN LEAVE."],
                     ["IT WANTS YOUR JOB", "SLEEP LESS OWE LESS", "IT GOT YOUR PARKING SPOT"]),
    "EVERNOON": (["YOUR OWN SUN. DON'T SHARE.", "WE DIMMED IT FOR THEM"],
                 ["DAYLIGHT FROM $9", "NIGHT IS A CHOICE", "THE SUN WAS GIVING IT AWAY"],
                 ["PAY OR IT GETS DARK", "SHADOWS BILLED SEPARATELY", "SUN SOLD OUT"]),
    "EDELMARK": (["NATURE HAD ITS TURN", "ROSES, CORRECTED", "WE PATENTED SPRING"],
                 ["BEES ARE BACK*", "NATURE HAD ITS TURN", "TREES, MINUS THE MESS"],
                 ["DON'T DRINK THE RAIN", "GRASS: COMING SOON", "THAT'S NOT A PIGEON"]),
    "GOODNIGHT": (["GATES ARE LOVE", "THE MOAT HAS OPINIONS"],
                  ["SLEEP. WE'LL WATCH.", "LOCK IT OR LOSE IT", "YOU SNORE. WE LOGGED IT."],
                  ["WE SEE YOU TOO", "HOME BY NINE OR WE HELP", "NICE WINDOW. SHAME."]),
    "TRES SOMBRAS": (["WE BOUGHT THE VIEW. AND DUG.", "RARE EARTH. RARER NOW."],
                     ["THE GROUND WAS IN THE WAY", "MIND THE HOLE", "IT WAS A BORING MOUNTAIN"],
                     ["WE LEFT YOU THE HOLE", "YOUR HOUSE IS MOSTLY COPPER", "DIG IN"]),
}  # fmt: skip


def shade(color, share=1.0):
    """From the light values of the old ads to the color on a screen."""
    return tuple(round(255 * min(1.0, c * share) ** (1 / 2.2)) for c in color)


class Art:
    """Draws one company's picture around a middle, with a size from there to its edge."""

    def __init__(self, image, x, y, size, main, second, back):
        self.draw = ImageDraw.Draw(image)
        self.x, self.y, self.size = x, y, size
        self.main, self.second, self.back = main, second, back

    def spots(self, points):
        return [(self.x + a * self.size, self.y + b * self.size) for a, b in points]

    def shape(self, points, color):
        self.draw.polygon(self.spots(points), fill=color)

    def disc(self, x, y, radius, color, tall=None):
        (a, b), (c, d) = self.spots([(x - radius, y - (tall or radius)), (x + radius, y + (tall or radius))])
        self.draw.ellipse((a, b, c, d), fill=color)

    def line(self, points, color, wide):
        self.draw.line(self.spots(points), fill=color, width=max(2, round(wide * self.size)), joint="curve")

    def bar(self, x, y, wide, high, color, corner=0.0):
        (a, b), (c, d) = self.spots([(x - wide / 2, y - high / 2), (x + wide / 2, y + high / 2)])
        self.draw.rounded_rectangle((a, b, c, d), corner * self.size, fill=color)

    def ring(self, x, y, wide, high, color, thick, turn=0.0):
        points = []
        for i in range(49):
            a = math.tau * i / 48
            p, q = math.cos(a) * wide, math.sin(a) * high
            points.append((x + p * math.cos(turn) - q * math.sin(turn), y + p * math.sin(turn) + q * math.cos(turn)))
        self.line(points, color, thick)

    def gristwell(self):
        self.disc(0, -0.25, 0.85, self.main, 0.6)
        self.bar(0, 0.0, 2, 0.3, self.back)
        self.bar(0, 0.06, 1.8, 0.16, (90, 190, 60), 0.08)
        self.bar(0, 0.24, 1.7, 0.2, self.second, 0.08)
        self.shape([(-0.85, 0.34), (0.85, 0.34), (0.3, 0.36), (0.0, 0.6), (-0.3, 0.36)], (255, 200, 40))
        self.bar(0, 0.58, 1.7, 0.36, self.main, 0.15)
        for x, y in [(-0.4, -0.55), (0.0, -0.65), (0.4, -0.52), (-0.15, -0.42), (0.25, -0.38)]:
            self.disc(x, y, 0.06, self.second, 0.035)

    def vantrel(self):
        self.bar(0, 0, 1.05, 1.95, self.main, 0.18)
        self.bar(0, 0, 0.92, 1.8, self.back, 0.12)
        self.shape([(-0.42, 0), (-0.2, -0.2), (0.2, -0.2), (0.42, 0), (0.2, 0.2), (-0.2, 0.2)], self.main)
        self.disc(0, 0, 0.17, (40, 150, 255))
        self.disc(0, 0, 0.08, self.back)

    def betterkin(self):
        glow = self.main
        self.disc(0, -0.68, 0.24, glow)
        self.disc(0, -0.68, 0.16, self.back)
        outline = [(-0.1, -0.42), (-0.48, -0.32), (-0.6, 0.25), (-0.44, 0.27), (-0.32, -0.1), (-0.3, 0.95),
                   (-0.06, 0.95), (0, 0.35), (0.06, 0.95), (0.3, 0.95), (0.32, -0.1), (0.44, 0.27), (0.6, 0.25),
                   (0.48, -0.32), (0.1, -0.42), (-0.1, -0.42)]  # fmt: skip
        self.line(outline, glow, 0.07)
        for i in range(3):
            self.ring(0, -0.1, 0.1 + i * 0.1, 0.1 + i * 0.1, self.second if i % 2 else glow, 0.04)

    def corvane(self):
        body = [(-1, 0.25), (-0.95, 0.0), (-0.5, -0.1), (-0.2, -0.38), (0.35, -0.38), (0.62, -0.08), (1, 0.05), (1, 0.28)]
        self.shape(body, self.main)
        self.shape([(-0.36, -0.1), (-0.16, -0.31), (0.3, -0.31), (0.46, -0.08), (0.4, 0.22), (-0.3, 0.22)], self.back)
        for x in (-0.6, 0.62):
            self.disc(x, 0.28, 0.22, self.back)
            self.disc(x, 0.28, 0.17, self.main)
            self.disc(x, 0.28, 0.08, self.second)
        self.bar(-0.9, 0.08, 0.2, 0.06, self.second)
        for y in (-0.2, 0.0):
            self.bar(-1.15, y, 0.4, 0.03, self.second)

    def softglove(self):
        shield = [(-0.75, -0.75), (0, -0.95), (0.75, -0.75), (0.7, 0.15), (0, 0.95), (-0.7, 0.15)]
        self.shape(shield, self.main)
        self.shape([(x * 0.84, y * 0.84) for x, y in shield], self.back)
        self.bar(0, 0.2, 0.62, 0.5, self.main, 0.14)
        for i in range(4):
            self.bar(-0.23 + i * 0.155, -0.18 - (0.1 if i in (1, 2) else 0), 0.13, 0.62, self.main, 0.06)
        self.line([(0.28, 0.25), (0.46, -0.02)], self.main, 0.14)

    def everwire(self):
        for i in range(5):
            high = 0.35 + i * 0.36
            color = self.main if i < 1 else self.second
            self.bar(-0.8 + i * 0.4, 0.85 - high / 2, 0.28, high, color, 0.04)
        self.line([(0.3, -0.8), (0.9, -0.2)], (230, 40, 30), 0.1)
        self.line([(0.9, -0.8), (0.3, -0.2)], (230, 40, 30), 0.1)

    def tolerable(self):
        for i, color in enumerate((self.second, self.main, self.second)):
            part = 1 - i * 0.28
            self.bar(0, 0, 0.62 * part, 1.9 * part, color, 0.06)
            self.bar(0, 0, 1.9 * part, 0.62 * part, color, 0.06)
        self.bar(0, 0, 0.1, 0.5, self.back)

    def unlikely(self):
        self.shape([(-1, 0)] + [(math.cos(a) * 1.0, -math.sin(a) * 0.85) for a in
                                [math.pi - i * math.pi / 24 for i in range(25)]] + [(1, 0)], self.main)  # fmt: skip
        for i in range(4):
            self.disc(-0.75 + i * 0.5, 0.02, 0.25, self.back, 0.16)
        self.line([(0, -0.9), (0, 0.75), (0.1, 0.9), (0.26, 0.86), (0.3, 0.7)], self.main, 0.07)
        for x, y in [(-0.7, 0.45), (-0.35, 0.7), (0.6, 0.45), (0.85, 0.75)]:
            self.line([(x, y), (x - 0.08, y + 0.2)], self.second, 0.05)

    def probable(self):
        for i in range(2):
            self.ring(0, 0, 0.98, 0.36, self.main, 0.06, math.pi / 3 * i + 0.3)
        self.disc(0, 0, 0.2, self.second)
        for x, y in [(0.9, 0.3), (-0.55, -0.72), (-0.9, -0.3)]:
            self.disc(x, y, 0.1, self.second)
        self.line([(-0.15, 0.95), (0.02, 0.6)], self.main, 0.05)

    def autoplay(self):
        self.disc(0, 0, 1, self.main)
        self.disc(0, 0, 0.88, self.back)
        self.shape([(-0.35, -0.62), (0.72, 0), (-0.35, 0.62)], self.second)
        self.disc(-0.02, 0, 0.22, (250, 250, 245), 0.16)
        self.disc(0.02, 0, 0.09, self.main)

    def lagoon(self):
        for row in range(4):
            points = [(-1 + i / 12, 0.1 + row * 0.27 + 0.09 * math.sin(i * 0.9 + row)) for i in range(25)]
            self.line(points, self.main if row % 2 else self.second, 0.1)
        self.disc(0, -0.5, 0.34, (240, 40, 60))
        for i in (1, 2):
            points = [(math.cos(a) * (0.34 + i * 0.2), -0.5 - math.sin(a) * (0.34 + i * 0.2)) for a in
                      [math.pi * (0.2 + k * 0.05) for k in range(13)]]  # fmt: skip
            self.line(points, self.main, 0.06)

    def ninth_bridge(self):
        self.bar(0, 0.05, 1.5, 1.3, self.main, 0.3)
        self.bar(0, -0.02, 1.2, 0.72, self.back, 0.2)
        for x in (-0.3, 0.3):
            self.disc(x, -0.05, 0.14, self.main)
        self.line([(-0.28, 0.2), (-0.1, 0.27), (0.1, 0.27), (0.28, 0.2)], self.main, 0.05)
        self.bar(0, -0.76, 0.08, 0.34, self.main)
        self.disc(0, -0.95, 0.1, (255, 70, 40))
        for x in (-0.86, 0.86):
            self.bar(x, 0.05, 0.16, 0.5, self.second, 0.06)

    def evernoon(self):
        for i in range(16):
            a, half = math.tau * i / 16, 0.07
            long = 1.0 if i % 2 else 0.84
            self.shape([(math.cos(a - half) * 0.62, math.sin(a - half) * 0.62), (math.cos(a) * long, math.sin(a) * long),
                        (math.cos(a + half) * 0.62, math.sin(a + half) * 0.62)], self.second)  # fmt: skip
        self.disc(0, 0, 0.52, self.second)
        self.bar(0, 0.05, 0.1, 0.34, self.main)
        self.disc(0, -0.2, 0.09, self.main)

    def edelmark(self):
        for side in (-1, 1):
            curve = [(0, 0.8)] + [(side * 0.62 * math.sin(i * math.pi / 14) , 0.8 - i * 1.6 / 14) for i in range(15)]
            self.shape(curve, self.main if side < 0 else self.second)
        self.line([(0, 1.0), (0, -0.7)], self.back, 0.05)
        for i in range(4):
            y = 0.45 - i * 0.3
            self.line([(-0.36, y - 0.2), (0, y), (0.36, y - 0.2)], self.back, 0.04)

    def goodnight(self):
        self.disc(0, 0, 0.9, self.main)
        self.disc(0.34, -0.2, 0.76, self.back)
        self.disc(0.35, 0.02, 0.34, self.main, 0.2)
        self.disc(0.35, 0.02, 0.15, self.back)
        for x, y, r in [(0.8, -0.75, 0.06), (0.55, -0.55, 0.04), (0.85, 0.6, 0.05)]:
            self.disc(x, y, r, self.main)

    def tres_sombras(self):
        for i in range(6):
            part = 1 - i * 0.16
            color = self.main if i % 2 == 0 else self.back
            self.shape([(-part, i * 0.07), (0, -part * 0.55 + i * 0.07), (part, i * 0.07), (0, part * 0.55 + i * 0.07)], color)
        for i in range(3):
            self.shape([(-0.7 + i * 0.6, -0.5), (-0.5 + i * 0.6, -0.95), (-0.3 + i * 0.6, -0.5)], self.second)


def wrap(line, widest):
    """Words in rows of about the same length, none longer than widest if that can be."""
    rows = [""]
    for word in line.split():
        if rows[-1] and len(rows[-1]) + 1 + len(word) > widest:
            rows.append("")
        rows[-1] = (rows[-1] + " " + word).strip()
    return rows


def write(image, box, rows, color, second, font=HEAVY, align="center"):
    """Fills the box with rows of words as large as they fit."""
    x0, y0, x1, y1 = box
    draw = ImageDraw.Draw(image)
    widest = max(ImageFont.truetype(font, 100).getlength(row) for row in rows)
    points = min((x1 - x0) / widest * 100, (y1 - y0) / len(rows) * 0.98)
    face = ImageFont.truetype(font, max(8, int(points)))
    high = points * 0.96
    top = (y0 + y1) / 2 - high * (len(rows) - 1) / 2
    for i, row in enumerate(rows):
        x, anchor = ((x0 + x1) / 2, "mm") if align == "center" else (x0, "lm")
        last = i == len(rows) - 1 and len(rows) > 1
        draw.text((x, top + i * high), row, second if last else color, face, anchor)


def fade(size, top, low):
    strip = Image.new("RGB", (1, size[1]))
    for y in range(size[1]):
        t = y / size[1]
        strip.putpixel((0, y), tuple(round(a + (b - a) * t) for a, b in zip(top, low)))
    return strip.resize(size)


def colors(company, flip):
    back, main, second = (shade(c) for c in old.COLORS[company])
    return (main, back, second) if flip else (back, main, second)


def readable(second, back):
    """The second color, or white or black where it would drown in the background."""
    gap = abs(sum(second) - sum(back))
    return second if gap > 260 else ((245, 240, 230) if sum(back) < 380 else (20, 18, 22))


def darker(back):
    """Pale colors only get a little darker, so that dark words still stand out."""
    return tuple(round(c * (0.82 if sum(back) > 480 else 0.45)) for c in back)


def picture(image, company, x, y, size, main, second, back):
    getattr(Art(image, x, y, size, main, second, back), company.lower().replace(" ", "_"))()


def tall(company, line, layout, dice):
    back, main, second = colors(company, layout == 3)
    wide, high = TALL
    words = readable(second, back)
    dark = darker(back)
    if layout == 0:  # A poster: picture, words, name.
        image = fade(TALL, back, dark)
        picture(image, company, wide / 2, 330, 108, main, words, back)
        write(image, (16, 560, 240, 1560), wrap(line, 7), main, words)
        write(image, (24, 1760, 232, 1900), company.split(), main, main, PLAIN)
    elif layout == 1:  # The name along the whole height.
        image = Image.new("RGB", TALL, back)
        strip = Image.new("RGB", (1380, 236), back)
        write(strip, (10, 0, 1370, 236), [company], main, main)
        image.paste(strip.rotate(90, expand=True), (10, 330))
        picture(image, company, wide / 2, 180, 100, main, words, back)
        write(image, (12, 1740, 244, 2030), wrap(line, 11), words, words, PLAIN)
    elif layout == 2:  # The picture over and over, with the words in a band.
        image = fade(TALL, dark, back)
        for i in range(7):
            picture(image, company, wide / 2 + (-1) ** i * 24, 150 + i * 292, 92, main, words, back)
        ImageDraw.Draw(image).rectangle((0, 700, wide, 1330), fill=main)
        write(image, (14, 730, 242, 1300), wrap(line, 8), back, back)
    else:  # Slanted stripes and words in the company's colors turned round.
        image = Image.new("RGB", TALL, back)
        draw = ImageDraw.Draw(image)
        stripe = tuple(round(b * 0.82 + m * 0.18) for b, m in zip(back, main))
        for y in range(-256, high, 256):
            draw.polygon([(0, y + 256), (wide, y), (wide, y + 128), (0, y + 384)], fill=stripe)
        write(image, (12, 120, 244, 1180), wrap(line, 7), main, words)
        draw.ellipse((14, 1310, 242, 1538), fill=main)
        picture(image, company, wide / 2, 1424, 76, back, words, main)
        write(image, (16, 1640, 240, 1800), company.split(), main, main, PLAIN)
    return image


def broad(company, line, layout, dice):
    back, main, second = colors(company, layout == 3)
    wide, high = WIDE
    words = readable(second, back)
    dark = darker(back)
    if layout == 0:  # Picture on the left, words on the right.
        image = fade(WIDE, back, dark)
        picture(image, company, 225, 250, 165, main, words, back)
        write(image, (430, 50, 1000, 390), wrap(line, 12), main, words, align="left")
        write(image, (430, 410, 760, 480), [company], main, main, PLAIN, "left")
    elif layout == 1:  # Only words, as large as they go.
        image = Image.new("RGB", WIDE, back)
        write(image, (30, 20, 994, 400), wrap(line, 15), main, words)
        ImageDraw.Draw(image).rectangle((0, 420, wide, high), fill=main)
        write(image, (40, 428, 984, 504), [company], back, back, PLAIN)
    elif layout == 2:  # A huge picture cut off at the edge, with the words over it.
        image = fade(WIDE, dark, back)
        faint = tuple(round(b * 0.68 + m * 0.32) for b, m in zip(back, main))
        picture(image, company, 850, 250, 290, faint, words, back)
        write(image, (40, 60, 555, 400), wrap(line, 10), main, main, align="left")
        write(image, (40, 420, 340, 480), [company], words, words, PLAIN, "left")
    else:  # Colors turned round, with the picture in a disc on the right.
        image = Image.new("RGB", WIDE, back)
        draw = ImageDraw.Draw(image)
        draw.polygon([(620, 0), (wide, 0), (wide, high), (760, high)], fill=main)
        picture(image, company, 870, 250, 125, back, words, main)
        write(image, (30, 40, 640, 380), wrap(line, 11), main, words, align="left")
        write(image, (30, 410, 420, 490), [company], main, main, PLAIN, "left")
    return image


def page(items, number, dice):
    sheet = Image.new("RGB", (2048, 2048))
    for i, (company, line) in enumerate(items[:4]):
        sheet.paste(tall(company, line, (i + number) % 4, dice), (i * 256, 0))
    for i, (company, line) in enumerate(items[4:]):
        sheet.paste(broad(company, line, (i + number * 3) % 4, dice), (1024, i * 512))
    return sheet


def pages():
    """The ads of every page. Companies take turns, so a level never repeats one on a page."""
    found = {}
    dice = random.Random(12)
    for level, name in enumerate(LEVELS):
        tone = [0, 0, 1, 1, 2, 2][level]
        names = sorted(LINES)
        dice.shuffle(names)
        for number in range(3):
            items = []
            for i in range(8):
                company = names[(number * 8 + i) % len(names)]
                lines = LINES[company][tone] if (i + level) % 4 else LINES[company][1]
                items.append((company, lines[(number + level + i) % len(lines)]))
            found[f"{name}_{number}"] = items, number
    for corp, company in CORPS.items():
        lines = [line for tone in LINES[company] for line in tone]
        lines = list(dict.fromkeys(lines))
        for number in range(2):
            items = [(company, lines[(i + number * 3) % len(lines)]) for i in range(8)]
            found[f"{corp}_{number}"] = items, number
    for building, company in BUILDINGS.items():
        lines = [LINES[company][tone][i] for i in range(3) for tone in (1, 0, 2) if i < len(LINES[company][tone])]
        found[building] = [(company, lines[i]) for i in (4, 1, 2, 3, 0, 5, 6, 7)], 0
    return found


def main():
    wanted = sys.argv[1:]
    for name, (items, number) in pages().items():
        if not wanted or name in wanted:
            path = TARGET / f"{name}.jpg"
            if name in BUILDINGS:
                path = TARGET.parent / f"buildings/{name}_ads.jpg"
            page(items, number, random.Random(number)).save(path, quality=82)


if __name__ == "__main__":
    main()
