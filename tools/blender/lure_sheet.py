"""Contact sheet of the luck lures, traced from the part data in src/shared/Visual/LureBuilder.luau.

Run with plain Python (numpy, Pillow), no Blender: python tools/blender/lure_sheet.py
Writes out/icons/sheet.png: every lure on its tile (LureTile's look), large, 60 px and 40 px, a black silhouette, and
turned 50 degrees.
"""
import json
import subprocess
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
PAID = ("RainbowLure", "VoidLure", "GlitchLure")
LIGHT = np.array([-0.4, 0.7, 0.6]) / np.linalg.norm([-0.4, 0.7, 0.6])


def turn(axis, deg):
    c, s = np.cos(np.radians(deg)), np.sin(np.radians(deg))
    return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]] if axis == "z" else [[c, 0, s], [0, 1, 0], [-s, 0, c]])


def hit(piece, origin, ray):
    """Depth and local normal of the first hit on a box, a wedge or an ellipsoid, scaled to a unit cube or sphere."""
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
        near, leave = enter.max(1), ((np.sign(r) - o) / r).min(1)
        normal = np.eye(3)[enter.argmax(1)] * -np.sign(r)
        if piece["kind"] != "Block":  # a wedge: the box cut by its slope
            slope = np.array([-1.0 if piece["kind"] == "TriR" else 1.0, 1.0, 0.0])
            toward, off = r @ slope, o @ slope
            cross = -off / np.where(np.abs(toward) < 1e-9, 1e-9, toward)
            normal = np.where(((toward < 0) & (cross > near))[:, None], slope, normal)
            near = np.where(toward < 0, np.maximum(near, cross), near)
            leave = np.where(toward > 0, np.minimum(leave, cross), leave)
            near = np.where((np.abs(toward) < 1e-9) & (off > 0), np.inf, near)
        near = np.where(near < leave, near, np.inf)
    normal = normal / half
    return near, normal / np.maximum(np.linalg.norm(normal, axis=1, keepdims=True), 1e-9)


def render(pieces, px, yaw=0, black=False, over=3):
    n = px * over
    g = ((np.arange(n) + 0.5) / n - 0.5) * 1.16  # the frame of LureTile's camera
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
        if piece.get("glow"):
            shade = np.ones(n * n)
        rgba[near, :3] = 0 if black else np.minimum(color * shade[near, None], 255)
        rgba[near, 3] = 255
        best = np.where(near, t, best)
    rgba[:, :3] *= rgba[:, 3:] / 255  # premultiplied, so edges average cleanly
    small = rgba.reshape(px, over, px, over, 4).mean((1, 3))
    small[..., :3] /= np.maximum(small[..., 3:] / 255, 1e-6)
    return Image.fromarray(small.clip(0, 255).astype("uint8"), "RGBA")


def rgb(color):
    return np.array([int(color[i : i + 2], 16) for i in (1, 3, 5)], float)


def tile(pieces, colors, px, rich, over=3):
    """LureTile without its corner work: gradient, light, rays (rich 2 and up), model, outline."""
    n, main, dark = px * over, rgb(colors["main"]), rgb(colors["dark"])
    g = (np.arange(n) + 0.5) / n
    x, y = np.meshgrid(g - 0.5, g - 0.5)
    k = g[:, None, None]
    img = (main * 0.6 + dark * 0.4) * (1 - 0.48 * k)
    img = np.broadcast_to(img, (n, n, 3)).copy()
    if rich:
        r, a = np.hypot(x, y), np.arctan2(y, x)
        light = main * 0.4 + 255 * 0.6
        for size in (0.46, 0.35, 0.24):
            img = np.where((r < size)[..., None], img * 0.82 + light * 0.18, img)
        if rich > 1:
            ray = (np.abs(np.sin(a * 5 + 0.4)) < 0.3) & (r < 0.5)
            fade = np.where(ray, 0.5 * (1 - r / 0.5), 0)[..., None]
            img = img * (1 - fade) + 255 * fade
    out = Image.fromarray(img.clip(0, 255).astype("uint8")).resize((px, px), Image.LANCZOS)
    big = render(pieces, px)
    out.paste(big, (0, 0), big)
    mask = Image.new("L", (n, n))
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, n - 1, n - 1], n // 5, 255)
    out.putalpha(mask.resize((px, px), Image.LANCZOS))
    ImageDraw.Draw(out).rounded_rectangle([0, 0, px - 1, px - 1], px // 5, outline="#14132A", width=max(2, px // 40))
    return out


def main():
    out = subprocess.run(["lune", "run", "tools/blender/lure_dump.luau"], cwd=ROOT, capture_output=True, text=True, check=True)
    data = json.loads(out.stdout)
    cell, order = 210, data["order"]
    sheet = Image.new("RGB", (cell * len(order), 520), "#5E86A8")
    draw = ImageDraw.Draw(sheet)
    font = ImageFont.load_default(18)
    for i, name in enumerate(order):
        pieces, x, rich = data["pieces"][name], i * cell, 3 if name in PAID else 1
        big = tile(pieces, data["colors"][name], 190, rich)
        sheet.paste(big, (x + 10, 10), big)
        draw.text((x + cell // 2, 215), f"{name} ({len(pieces)})", "white", font, anchor="mm")
        for px, left in ((60, 10), (40, 80)):
            small = tile(pieces, data["colors"][name], px, rich)
            sheet.paste(small, (x + left, 235), small)
        shape = render(pieces, 64, black=True)
        draw.rectangle([x + 130, 233, x + 194, 297], fill="white")
        sheet.paste(shape, (x + 130, 233), shape)
        side = render(pieces, 190, yaw=50)
        sheet.paste(side, (x + 10, 315), side)
    path = ROOT / "out/icons/sheet.png"
    path.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(path)
    print(path)


main()
