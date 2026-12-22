# Cuts the ChatGPT icon sheets (transparent PNG) into single 512 x 512 icons and draws a contact sheet.
#   python tools/cut_icons.py
import os
import re
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SRC = os.path.join(ROOT, "assets/source/chatgpt/icons_2026-12-22")
SHEETS = {  # file: (columns, rows, names, output folder)
    "lures_paid.png": (3, 1, ["RainbowLure", "VoidLure", "GlitchLure"], "assets/icons/lures"),
    "lures_basic.png": (3, 2, ["Jig", "Spoon", "Spinner", "Crankbait", "Popper", "Squid"], "assets/icons/lures"),
    "packs.png": (3, 1, ["reachPack1", "reachPack2", "reachPack3"], "assets/robux"),
    "eggs.png": (2, 2, ["christmasEggs1", "christmasEggs3", "christmasEggs10", "christmasEggs50"], "assets/robux"),
    "luck_a.png": (3, 2, ["depth", "rewards", "plants", "christmas", "charms", "boost"], "assets/icons/luck"),
    "luck_b.png": (2, 2, ["waters", "cast", "super", "egg"], "assets/icons/luck"),
}


def bands(used, count):
    """Splits a row of used / empty lines into `count` groups at its widest empty gaps."""
    first, last = used.index(True), len(used) - 1 - used[::-1].index(True)
    gaps, start = [], None
    for i in range(first, last + 1):
        if not used[i] and start is None:
            start = i
        if used[i] and start is not None:
            gaps.append((i - start, start, i))
            start = None
    cuts = sorted(sorted(gaps, reverse=True)[: count - 1], key=lambda g: g[1])
    assert len(cuts) == count - 1, "icons touch: no empty gap"
    edges = [first] + [e for g in cuts for e in g[1:]] + [last + 1]
    return list(zip(edges[::2], edges[1::2]))


def lines(mask, axis):
    w, h = mask.size
    small = mask.resize((w, 1) if axis == 0 else (1, h), Image.Resampling.BOX)
    full = mask.point(lambda a: 255 if a else 0)
    if axis == 0:
        return [full.crop((x, 0, x + 1, h)).getbbox() is not None for x in range(small.size[0])]
    return [full.crop((0, y, w, y + 1)).getbbox() is not None for y in range(small.size[1])]


done = []
for file, (cols, rows, names, folder) in SHEETS.items():
    path = os.path.join(SRC, file)
    if not os.path.exists(path):
        print("missing", file)
        continue
    sheet = Image.open(path).convert("RGBA")
    solid = sheet.getchannel("A").point(lambda a: 255 if a > 24 else 0)
    os.makedirs(os.path.join(ROOT, folder), exist_ok=True)
    i = 0
    for top, bottom in bands(lines(solid, 1), rows):
        row = solid.crop((0, top, sheet.width, bottom))
        for left, right in bands(lines(row, 0), cols):
            box = solid.crop((left, top, right, bottom)).getbbox()
            icon = sheet.crop((left + box[0], top + box[1], left + box[2], top + box[3]))
            side = round(max(icon.size) * 1.04)
            square = Image.new("RGBA", (side, side))
            square.paste(icon, ((side - icon.width) // 2, (side - icon.height) // 2))
            square.resize((512, 512), Image.Resampling.LANCZOS).save(os.path.join(ROOT, folder, names[i] + ".png"))
            done.append(os.path.join(ROOT, folder, names[i] + ".png"))
            i += 1

contact = Image.new("RGB", (5 * 220, ((len(done) + 4) // 5) * 290), "#1d2b53")
for i, path in enumerate(done):
    icon = Image.open(path)
    x, y = i % 5 * 220, i // 5 * 290
    contact.paste(Image.new("RGB", (200, 270), ["#2563c9", "#7a2fd0", "#c23b6b", "#1c8f6a", "#d9822b"][i % 5]), (x + 10, y + 10))
    for size, at in ((180, (x + 20, y + 15)), (60, (x + 80, y + 205))):
        small = icon.resize((size, size), Image.Resampling.LANCZOS)
        contact.paste(small, at, small)
os.makedirs(os.path.join(ROOT, "out/icons"), exist_ok=True)
contact.save(os.path.join(ROOT, "out/icons/chatgpt.png"))
print(len(done), "icons")

# the sheets the game loads: one upload holds 16 icons (order and grid: src/shared/Config/IconArt.luau)
config = open(os.path.join(ROOT, "src/shared/Config/IconArt.luau"), encoding="utf8").read()
order = re.findall(r'"(\w+)"', re.search(r"IconArt\.order = \{(.*?)\n\}", config, re.S).group(1))
files = {os.path.splitext(os.path.basename(p))[0]: p for p in done}
assert sorted(order) == sorted(files), "IconArt.order and the cut icons differ"
for n in range(0, len(order), 16):
    sheet = Image.new("RGBA", (1024, 1024))
    for i, name in enumerate(order[n : n + 16]):
        sheet.paste(Image.open(files[name]).resize((248, 248), Image.Resampling.LANCZOS), (i % 4 * 256 + 4, i // 4 * 256 + 4))
    sheet.save(os.path.join(ROOT, f"assets/icons/sheet{n // 16 + 1}.png"))
