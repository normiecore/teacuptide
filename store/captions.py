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
    ("crab", "Your home is on\na giant hermit crab", "#e4573a", CREAM),
    ("river", "Take a kayak\nover the waterfall", "#1f5a4c", CREAM),
    ("cup", "Lower a cup into the\nsea. Who climbs in?", "#cfe3ec", SEA),
    ("friends", "Bring three\nfriends home", "#f2c46b", SEA),
    ("tea", "Have a wombat\nover for tea", "#1f5a4c", CREAM),
    ("village", "Draw a room, then\nput another on top", SEA, CREAM),
    ("indoors", "Furnish it\nand move in", "#cfe3ec", SEA),
    ("supper", "Grow your supper,\nthen cook it", "#e4573a", CREAM),
    ("knits", "Knit something\nfor everybody", "#f2c46b", SEA),
    ("town", "Find the town at\nthe top of the hill", SEA, CREAM),
]

taken, out = Path(sys.argv[1]), Path(sys.argv[2])
for size in (SIZE, MEDIUM):
    (out / f"{size[0]}x{size[1]}").mkdir(parents=True, exist_ok=True)
font = ImageFont.truetype(str(Path(__file__).parent.parent / "game/fonts/Alegreya.ttf"), 134)
font.set_variation_by_axes([700])
for n, (name, words, paper, ink) in enumerate(SET, 1):
    if not (taken / f"{name}.png").exists():  # Only some were taken this time.
        print("No picture yet:", name)
        continue
    card = Image.new("RGB", SIZE, paper)
    ImageDraw.Draw(card).multiline_text((SIZE[0] / 2, 262), words, font=font, fill=ink, anchor="mm", align="center", spacing=22)
    wide = 1080
    shot = Image.open(taken / f"{name}.png").convert("RGB").resize((wide, round(wide * SIZE[1] / SIZE[0])), Image.LANCZOS)
    edge = Image.new("L", (shot.width * 2, shot.height * 2), 0)
    ImageDraw.Draw(edge).rounded_rectangle((0, 0, edge.width - 1, edge.height - 1), 160, fill=255)
    card.paste(shot, ((SIZE[0] - wide) // 2, 476), edge.resize(shot.size, Image.LANCZOS))
    for size in (SIZE, MEDIUM):
        (card if size == SIZE else card.resize(size, Image.LANCZOS)).save(out / f"{size[0]}x{size[1]}" / f"{n:02d}-{name}.png", optimize=True)
