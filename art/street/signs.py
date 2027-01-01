"""Paints what protesters hold: twelve cardboard signs and three long banners, in one image.

Run: python3 art/street/signs.py
It needs Pillow. The signs fill three rows of four, and each banner fills a row below them.
"""

import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
FONT = ROOT / "assets/fonts/ibm_plex_sans_condensed_semibold.ttf"
CELL = 256
INK, RED, BLUE, PAPER = (24, 22, 24), (190, 24, 18), (20, 60, 150), (222, 216, 200)
CARD, YELLOW, PINK = (176, 138, 92), (236, 196, 40), (232, 130, 160)

SIGNS = [
    (PAPER, RED, "NO"),
    (CARD, INK, "MY RENT\nATE MY\nRENT"),
    (PAPER, INK, "FAIR PAY\nFAIR AIR"),
    (YELLOW, INK, "I READ\nTHE\nTERMS"),
    (PAPER, BLUE, "MY NURSE\nIS AN\nAD"),
    (RED, PAPER, "STOP"),
    (CARD, INK, "PAY US\nIN\nMONEY"),
    (PINK, INK, "HONK IF\nYOU'RE\nBILLED"),
    (PAPER, RED, "BREATHING\nIS NOT\nA PERK"),
    (YELLOW, RED, "OUR\nBLOCK"),
    (CARD, INK, "I HAD\nPLANS"),
    (PAPER, INK, "ASK ME\nABOUT\nMY LUNGS"),
]
BANNERS = [
    (PAPER, RED, "WE ARE NOT CONTENT"),
    (RED, PAPER, "THIS STREET IS OURS"),
    (YELLOW, INK, "CANCEL OUR SUBSCRIPTION"),
]


def paint(size, back, ink, words, dice):
    """Brush lettering: every letter sits a little differently."""
    image = Image.new("RGB", size, back)
    lines = words.split("\n")
    high = size[1] / (len(lines) + 0.35)
    widest = max(ImageFont.truetype(FONT, 100).getlength(line) for line in lines)
    points = min(high * 1.05, size[0] * 0.86 / widest * 100)
    font = ImageFont.truetype(FONT, int(points))
    for row, line in enumerate(lines):
        x = (size[0] - font.getlength(line)) / 2
        y = size[1] / 2 + (row - (len(lines) - 1) / 2) * min(high, points * 1.02)
        for letter in line:
            wide = font.getlength(letter)
            tile = Image.new("L", (int(points * 1.6), int(points * 1.8)), 0)
            middle = (tile.width / 2, tile.height / 2)
            ImageDraw.Draw(tile).text(middle, letter, 255, font, "mm", stroke_width=int(points / 28))
            tile = tile.rotate(dice.uniform(-5, 5), Image.BICUBIC)
            spot = (x + wide / 2 - middle[0], y - middle[1] + dice.uniform(-0.03, 0.03) * points)
            image.paste(Image.new("RGB", tile.size, ink), (int(spot[0]), int(spot[1])), tile)
            x += wide
    edge = ImageDraw.Draw(image)
    edge.rectangle((0, 0, size[0] - 1, size[1] - 1), outline=tuple(int(c * 0.6) for c in back), width=4)
    return image.filter(ImageFilter.GaussianBlur(0.6))


def main():
    dice = random.Random(4)
    sheet = Image.new("RGB", (CELL * 4, CELL * 6))
    for i, sign in enumerate(SIGNS):
        sheet.paste(paint((CELL, CELL), *sign, dice), (i % 4 * CELL, i // 4 * CELL))
    for i, banner in enumerate(BANNERS):
        sheet.paste(paint((CELL * 4, CELL), *banner, dice), (0, (3 + i) * CELL))
    sheet.save(ROOT / "assets/city/street/protest_signs.jpg", quality=88)


if __name__ == "__main__":
    main()
