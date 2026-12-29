"""Puts the App Store's captions above pictures taken by game/tests/store_pictures.gd. Needs Pillow.

    python3 store/captions.py FOLDER_OF_PICTURES OUT_FOLDER
"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

SIZE = (1320, 2868)  # The large iPhone.
MEDIUM = (1206, 2622)  # The size Apple asks for. The same picture, a little smaller.
CREAM, SEA = "#fdf6e6", "#143040"
# Which picture, what it says, the paper and the ink. The first three show in search results.
SET = [
    ("crab", "You wake up on the back\nof a giant hermit crab.", "#e4573a", CREAM),
    ("cup", "You let a teacup down into\nthe sea to see who climbs in.", "#cfe3ec", SEA),
    ("tea", "The wombat has come\nround for tea again.", "#1f5a4c", CREAM),
    ("knits", "The penguin needed a hat,\nso you knitted one.", "#f2c46b", SEA),
    ("village", "It started as one hut\nand you kept adding rooms.", "#cfe3ec", SEA),
    ("friends", "Up to three friends\ncan come round at once.", "#e4573a", CREAM),
    ("indoors", "Your house was on a\ndifferent beach yesterday.", SEA, CREAM),
]

taken, out = Path(sys.argv[1]), Path(sys.argv[2])
for size in (SIZE, MEDIUM):
    (out / f"{size[0]}x{size[1]}").mkdir(parents=True, exist_ok=True)


def fitting(draw, words):  # As large as the paper takes.
    for high in range(134, 60, -4):
        font = ImageFont.truetype(str(Path(__file__).parent.parent / "game/fonts/Alegreya.ttf"), high)
        font.set_variation_by_axes([700])
        if draw.multiline_textbbox((0, 0), words, font=font)[2] <= 1200:
            return font


for n, (name, words, paper, ink) in enumerate(SET, 1):
    if not (taken / f"{name}.png").exists():  # Only some were taken this time.
        print("No picture yet:", name)
        continue
    card = Image.new("RGB", SIZE, paper)
    draw = ImageDraw.Draw(card)
    draw.multiline_text((SIZE[0] / 2, 262), words, font=fitting(draw, words), fill=ink, anchor="mm", align="center", spacing=22)
    wide = 1080
    shot = Image.open(taken / f"{name}.png").convert("RGB").resize((wide, round(wide * SIZE[1] / SIZE[0])), Image.LANCZOS)
    edge = Image.new("L", (shot.width * 2, shot.height * 2), 0)
    ImageDraw.Draw(edge).rounded_rectangle((0, 0, edge.width - 1, edge.height - 1), 160, fill=255)
    card.paste(shot, ((SIZE[0] - wide) // 2, 476), edge.resize(shot.size, Image.LANCZOS))
    for size in (SIZE, MEDIUM):
        (card if size == SIZE else card.resize(size, Image.LANCZOS)).save(out / f"{size[0]}x{size[1]}" / f"{n:02d}-{name}.png", optimize=True)
