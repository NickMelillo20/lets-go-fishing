"""Contact sheet of the luck roll models, traced from the part data in src/shared/Visual/LuckModels.luau.

Run with plain Python (numpy, Pillow), no Blender: python tools/blender/luck_sheet.py
Writes out/icons/luck.png: large, 60 px, 60 px silhouette, and turned 50 degrees. Fails on a model with more
than 24 parts or with two visible faces of different colors in one plane (they would flicker).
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


def rounded(o, r, axes):
    """Entry, exit and entry normal of the unit circle (two axes) or unit sphere (three)."""
    mask = np.zeros(3)
    mask[axes] = 1
    o, r = o * mask, r * mask
    a, b = max(r @ r, 1e-12), o @ r
    disc = b * b - a * ((o * o).sum(1) - 1)
    root = np.sqrt(np.maximum(disc, 0))
    near, far = np.where(disc > 0, (-b - root) / a, np.inf), np.where(disc > 0, (-b + root) / a, -np.inf)
    return near, far, o + np.where(disc > 0, near, 0)[:, None] * r


def planes(o, r, faces):
    """Entry, exit and entry normal of the space inside planes n.p <= k."""
    near, far, normal = np.full(len(o), -np.inf), np.full(len(o), np.inf), np.zeros_like(o)
    for n, k in faces:
        n = np.array(n, float)
        speed, gap = r @ n, k - o @ n
        if abs(speed) < 1e-9:
            far = np.where(gap < 0, -np.inf, far)
            continue
        t = gap / speed
        if speed < 0:
            normal[t > near] = n
            near = np.maximum(near, t)
        else:
            far = np.minimum(far, t)
    return near, far, normal


def hit(piece, origin, ray):
    half = np.array(piece["size"]) / 2
    o, r = origin / half, ray / half
    box = [(s * np.eye(3)[a], 1) for a in range(3) for s in (-1, 1)]
    kind = piece["kind"]
    if kind == "Ball":
        near, far, normal = rounded(o, r, [0, 1, 2])
    elif kind in ("Disc", "Tube"):
        axis = 2 if kind == "Disc" else 1
        n1, f1, m1 = rounded(o, r, [a for a in range(3) if a != axis])
        n2, f2, m2 = planes(o, r, box[axis * 2 : axis * 2 + 2])
        near, far, normal = np.maximum(n1, n2), np.minimum(f1, f2), np.where((n1 > n2)[:, None], m1, m2)
    else:
        if kind != "Block":
            box.append(([1 if kind == "WedgeL" else -1, 1, 0], 0))
        near, far, normal = planes(o, r, box)
    near = np.where(near < far, near, np.inf)
    normal = normal / half
    return near, normal / np.maximum(np.linalg.norm(normal, axis=1, keepdims=True), 1e-9)


def render(pieces, px, yaw=0, black=False, over=3):
    n = px * over
    g = (np.arange(n) + 0.5) / n * 1.16 - 0.58
    x, y = np.meshgrid(g, -g)
    origin = np.stack([x.ravel(), y.ravel(), np.full(n * n, 3.0)], 1)
    best, rgba = np.full(n * n, np.inf), np.zeros((n * n, 4))
    depths = []
    for piece in pieces:
        m = turn("y", yaw) @ turn("z", piece["rot"])
        at = turn("y", yaw) @ np.array(piece["at"], float)
        t, normal = hit(piece, (origin - at) @ m, np.array([0, 0, -1.0]) @ m)
        near = t < best
        color = np.array([int(piece["color"][i : i + 2], 16) for i in (1, 3, 5)])
        shade = np.full(len(t), 1.08) if piece["neon"] else 0.72 + 0.38 * np.maximum(normal @ m.T @ LIGHT, 0)
        rgba[near, :3] = 0 if black else np.minimum(color * shade[near, None], 255)
        rgba[near, 3] = 255
        best = np.where(near, t, best)
        depths.append((t, normal @ m.T))
    # pixels where the front face lies in the same plane as a face of another color
    seen = np.isfinite(best)
    tie = [seen & (np.abs(np.where(seen, t, 0) - np.where(seen, best, 9)) < 1e-4) for t, _ in depths]
    flicker = sum(
        int((tie[i] & tie[j] & ((depths[i][1] * depths[j][1]).sum(1) > 0.9999)).sum())
        for i in range(len(pieces))
        for j in range(i)
        if pieces[i]["color"] != pieces[j]["color"]
    )
    rgba[:, :3] *= rgba[:, 3:] / 255  # premultiplied, so edges average cleanly
    small = rgba.reshape(px, over, px, over, 4).mean((1, 3))
    small[..., :3] /= np.maximum(small[..., 3:] / 255, 1e-6)
    return Image.fromarray(small.clip(0, 255).astype("uint8"), "RGBA"), flicker


def main():
    out = subprocess.run(["lune", "run", "tools/blender/luck_dump.luau"], cwd=ROOT, capture_output=True, text=True, check=True)
    data = json.loads(out.stdout)
    cell, order, bad = 300, data["order"] + ["bobber"], []
    cols = 6
    sheet = Image.new("RGB", (cell * cols, 480 * 2), "#20283A")
    draw = ImageDraw.Draw(sheet)
    font = ImageFont.load_default(20)
    for i, name in enumerate(order):
        pieces, x, y = data["pieces"][name], i % cols * cell, i // cols * 480
        dark = data["colors"].get(name, {"dark": "#3A4560"})["dark"]
        draw.rounded_rectangle([x + 6, y + 6, x + 294, y + 294], 24, dark)
        big, flat = render(pieces, 280)
        sheet.paste(big, (x + 10, y + 10), big)
        draw.text((x + 150, y + 312), f"{name} ({len(pieces)})", "white", font, anchor="mm")
        tiny, _ = render(pieces, 60)
        draw.rounded_rectangle([x + 10, y + 340, x + 74, y + 404], 8, dark)
        sheet.paste(tiny, (x + 12, y + 342), tiny)
        shape, _ = render(pieces, 60, black=True)
        draw.rectangle([x + 84, y + 340, x + 148, y + 404], fill="white")
        sheet.paste(shape, (x + 86, y + 342), shape)
        side, turned = render(pieces, 130, yaw=50)
        sheet.paste(side, (x + 158, y + 335), side)
        if len(pieces) > 24 or flat + turned > 8:
            bad.append(f"{name}: {len(pieces)} parts, {flat} + {turned} flickering pixels")
        ys = [r for r in np.asarray(big)[..., 3].any(1).nonzero()[0]]
        print(name, len(pieces), "parts, height", round((ys[-1] - ys[0] + 1) / 280 * 1.16, 2))
    path = ROOT / "out/icons/luck.png"
    path.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(path)
    print(path)
    assert not bad, bad


main()
