"""Contact sheet of the luck lures, traced from the part data in src/shared/Visual/LureBuilder.luau.

Run with plain Python (numpy, Pillow), no Blender: python tools/blender/lure_sheet.py
Writes out/lures/sheet.png: large, 40 px (real size and enlarged), black silhouettes, and turned 50 degrees.
"""
import json
import subprocess
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
LIGHT = np.array([-0.4, 0.7, 0.6]) / np.linalg.norm([-0.4, 0.7, 0.6])


def turn(axis, deg):
    c, s = np.cos(np.radians(deg)), np.sin(np.radians(deg))
    return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]] if axis == "z" else [[c, 0, s], [0, 1, 0], [-s, 0, c]])


def hit(piece, origin, ray):
    """Depth and local normal of the first hit on a box or an ellipsoid, scaled to a unit cube or sphere."""
    half = np.array(piece["size"]) / 2
    o, r = origin / half, ray / half
    if piece["kind"] == "Ball":
        a, b = r @ r, o @ r
        disc = b * b - a * ((o * o).sum(1) - 1)
        near = np.where(disc > 0, (-b - np.sqrt(np.maximum(disc, 0))) / a, np.inf)
        normal = o + np.where(disc > 0, near, 0)[:, None] * r
    else:
        r = np.where(np.abs(r) < 1e-9, 1e-9, r)
        enter = (-np.sign(r) - o) / r
        near = enter.max(1)
        normal = np.eye(3)[enter.argmax(1)] * -np.sign(r)
        near = np.where(near < ((np.sign(r) - o) / r).min(1), near, np.inf)
    normal = normal / half
    return near, normal / np.maximum(np.linalg.norm(normal, axis=1, keepdims=True), 1e-9)


def render(pieces, px, yaw=0, black=False, over=3):
    n = px * over
    g = (np.arange(n) + 0.5) / n * 1.1 - 0.55
    x, y = np.meshgrid(g, -g)
    origin = np.stack([x.ravel(), y.ravel(), np.full(n * n, 3.0)], 1)
    best, rgba = np.full(n * n, np.inf), np.zeros((n * n, 4))
    for piece in pieces:
        m = turn("y", yaw) @ turn("z", piece["rot"])
        at = turn("y", yaw) @ np.array(piece["at"], float)
        t, normal = hit(piece, (origin - at) @ m, np.array([0, 0, -1.0]) @ m)
        near = t < best
        color = np.array([int(piece["color"][i : i + 2], 16) for i in (1, 3, 5)])
        shade = 0.72 + 0.38 * np.maximum(normal @ m.T @ LIGHT, 0)
        rgba[near, :3] = 0 if black else np.minimum(color * shade[near, None], 255)
        rgba[near, 3] = 255
        best = np.where(near, t, best)
    rgba[:, :3] *= rgba[:, 3:] / 255  # premultiplied, so edges average cleanly
    small = rgba.reshape(px, over, px, over, 4).mean((1, 3))
    small[..., :3] /= np.maximum(small[..., 3:] / 255, 1e-6)
    return Image.fromarray(small.clip(0, 255).astype("uint8"), "RGBA")


def main():
    out = subprocess.run(["lune", "run", "tools/blender/lure_dump.luau"], cwd=ROOT, capture_output=True, text=True, check=True)
    data = json.loads(out.stdout)
    cell, order = 210, data["order"]
    sheet = Image.new("RGB", (cell * len(order), 720), "#5E86A8")
    draw = ImageDraw.Draw(sheet)
    draw.rectangle([0, 245, sheet.width, 480], fill="#20283A")
    font = ImageFont.load_default(18)
    for i, name in enumerate(order):
        pieces, x = data["pieces"][name], i * cell
        big = render(pieces, 190)
        sheet.paste(big, (x + 10, 10), big)
        draw.text((x + cell // 2, 222), f"{name} ({len(pieces)})", "white", font, anchor="mm")
        tiny = render(pieces, 40)
        sheet.paste(tiny, (x + 10, 265), tiny)
        draw.rounded_rectangle([x + 10, 330, x + 50, 370], 6, data["colors"][name]["dark"])
        sheet.paste(tiny, (x + 10, 330), tiny)
        zoom = tiny.resize((140, 140), Image.NEAREST)
        sheet.paste(zoom, (x + 62, 255), zoom)
        shape = render(pieces, 64, black=True)
        draw.rectangle([x + 70, 405, x + 134, 469], fill="white")
        sheet.paste(shape, (x + 70, 405), shape)
        side = render(pieces, 190, yaw=50)
        sheet.paste(side, (x + 10, 500), side)
    path = ROOT / "out/lures/sheet.png"
    path.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(path)
    print(path)


main()
