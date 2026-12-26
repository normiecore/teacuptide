"""Makes the pictures of what things are made of: game/look/tex/stuffs.png, one square each, and game/look/stuffs.json,
which lists them. Run from anywhere: python3 game/tools/kiln/stuffs.py [name ...] (with names, only those are made again).

Each stuff is a function in stuffs/*.py that returns a dict:
  height     N x N array, in metres. The slope and where glaze gathers come from this.
  tile       how many metres of the thing one picture covers
  relief     how strongly its slopes catch the light (1 is true to the height)
  pool       how much more glaze gathers in the low places than the high ones
  coat       how shiny: 1 is a full glaze, under 0.15 is matt
  ink, ink_color, inked   a drawing on top (N x N, 0 to 1), its colour and how strong
  whole      the picture is laid once over the whole part, such as one leaf, and does not repeat
  ground     laid by where it is, seen from above, so that neighbouring pieces join
  picture    the name of another stuff whose picture it shares, when only the numbers differ
  along      it runs along the part (down the picture), as grain, fur and feathers do
The order of the list is the number stored in models, so add new ones at the end of ORDER and never move one.
The picture holds 72, and those that share one need no room in it if they come last. For more, raise `tall` in main() and slices/vertical in look/tex/stuffs.png.import together (the paint
takes 96 at most, see stuffs.gd and paint.gdshader)."""
import importlib, inspect, json, os, sys
import numpy as np
from PIL import Image

here = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [here, here + "/stuffs"]
game = os.path.normpath(here + "/../..")
ORDER = ["clay", "smooth", "thrown", "crackle", "skin", "eye", "iron", "wood", "bark", "cloth", "knit", "wicker", "rope", "hair", "straw",
         "stone", "rock", "shingle", "sand", "wet_sand", "soil", "grass", "moss", "dry_grass", "leaf", "petal", "leaf_clump", "frond",
         "spiral_shell", "crab_shell", "coral", "ice", "fur", "feather", "scale", "wet_skin", "wing",
         "thatch", "brick", "tiles", "plaster", "boards", "brass", "cactus", "spines", "cone_scale", "turtle_plate", "beetle",
         "tobikanna", "takokarakusa", "aztec_lines", "water_weed", "carved_petals", "poured", "copper_splash",
         "cranes", "tulips", "carnations", "garden_stems", "octopus", "dolphins", "hares_fur", "feathered", "ships", "gold_mended", "glazed_brick",
         "tweed_knit", "cable_knit", "lace_knit", "two_colour_knit", "cotton_knit", "merino_knit", "alpaca_knit", "silk_knit"]
SIZE, WIDE = 256, 8


def load():
    out = {}
    for f in sorted(os.listdir(here + "/stuffs")):
        if f.endswith(".py"):
            m = importlib.import_module(f[:-3])
            out.update({k: v for k, v in vars(m).items() if inspect.isfunction(v) and v.__module__ == m.__name__ and not k.startswith("_")})
    return out


def picture(d):
    """The four channels of one stuff, SIZE x SIZE x 4 bytes."""
    h = d["height"]; n = h.shape[0]; per = d["tile"] / n
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / (2 * per)
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) / (2 * per)
    if d.get("whole"):  # Its edges don't meet.
        gx[:, [0, -1]] = 0; gy[[0, -1]] = 0
    low, high = np.percentile(h, [2, 98])
    b = np.clip((h - low) / max(high - low, 1e-9), 0, 1) if high - low > 1e-7 else np.full_like(h, 0.5)
    b = np.clip(b - b.mean() + 0.5, 0, 1)
    ink = d.get("ink", np.zeros_like(h))
    k = n // SIZE
    small = lambda a: a.reshape(SIZE, k, SIZE, k).mean((1, 3))
    enc = lambda g: 0.502 + 0.498 * np.clip(small(np.clip(g, -1.5, 1.5)), -1, 1)
    return (np.stack([enc(gx), enc(gy), small(b), small(ink)], -1) * 255 + 0.5).clip(0, 255).astype("u1")


def main(only):
    made = load()
    missing = [n for n in ORDER if n not in made]; extra = [n for n in made if n not in ORDER]
    if missing or extra:
        sys.exit(f"ORDER and stuffs/*.py differ. Not made: {missing}. Not in ORDER: {extra}")
    tall = 9
    sheet_file, list_file = game + "/look/tex/stuffs.png", game + "/look/stuffs.json"
    sheet = np.zeros((tall * SIZE, WIDE * SIZE, 4), "u1"); sheet[..., :2] = 128
    if only and os.path.exists(sheet_file):
        kept = np.array(Image.open(sheet_file)); sheet[:kept.shape[0]] = kept; before = {e["name"]: e for e in json.load(open(list_file))}
    rows = []
    for i, name in enumerate(ORDER):
        if only and name not in only and name in before:
            rows.append(before[name]); continue
        d = made[name]()
        layer = ORDER.index(d.get("picture", name))
        if layer == i:
            y, x = i // WIDE * SIZE, i % WIDE * SIZE
            sheet[y:y + SIZE, x:x + SIZE] = picture(d)
        rows.append({"name": name, "layer": layer, "tile": d["tile"], "relief": d.get("relief", 1.0), "pool": d.get("pool", 0.5), "coat": d.get("coat", 1.0),
                     "ink": d.get("ink_color", "#000000"), "inked": d.get("inked", 0.0), "whole": bool(d.get("whole")), "ground": bool(d.get("ground")), "along": bool(d.get("along"))})
    Image.fromarray(sheet).save(sheet_file, optimize=True)
    with open(list_file, "w") as f:
        f.write("[\n" + ",\n".join("\t" + json.dumps(r) for r in rows) + "\n]\n")
    print(len(rows), "stuffs,", os.path.getsize(sheet_file) // 1024, "KB")


if __name__ == "__main__":
    main(sys.argv[1:])
