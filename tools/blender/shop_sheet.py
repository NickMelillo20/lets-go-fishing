"""Contact sheet of the Reach pack shop models (src/shared/Visual/ShopModels.luau), seen from -Z like the shop card.

Run with plain Python (numpy, Pillow), no Blender: python tools/blender/shop_sheet.py
Writes out/icons/packs.png: large and 60 px on dark red and blue tiles, plus black silhouettes. Fails if a model is
off center, or if two faces of different colors share a plane (they would flicker in Roblox).
"""
import json
import subprocess
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
LIGHT = np.array([0.4, 0.7, 1.0]) / np.linalg.norm([0.4, 0.7, 1.0])
VIEW = np.diag([-1.0, 1.0, -1.0])  # the camera stands at -Z
RED, BLUE = "#6E1F2B", "#1B3F8F"


def hit(part, o, r):
    """Depth and local normal of the first hit on a box, an ellipsoid or a cylinder along X, as a unit shape."""
    half = np.array(part["size"]) / 2
    o, r = o / half, np.where(np.abs(r) < 1e-9, 1e-9, r) / half
    if part["shape"] == "Block":
        enter, leave = (-np.sign(r) - o) / r, (np.sign(r) - o) / r
        near, normal = enter.max(1), np.eye(3)[enter.argmax(1)] * -np.sign(r)
        near = np.where(near < leave.min(1), near, np.inf)
    else:
        k = slice(0, 3) if part["shape"] == "Ball" else slice(1, 3)
        a, b = r[k] @ r[k], o[:, k] @ r[k]
        disc = b * b - a * ((o[:, k] ** 2).sum(1) - 1)
        root = np.sqrt(np.maximum(disc, 0))
        near = np.where(disc > 0, (-b - root) / a, np.inf)
        normal = np.zeros_like(o)
        normal[:, k] = (o + np.where(disc > 0, near, 0)[:, None] * r)[:, k]
        if part["shape"] == "Disc":
            cap, out = (-np.sign(r[0]) - o[:, 0]) / r[0], (np.sign(r[0]) - o[:, 0]) / r[0]
            on_cap = cap > near
            normal[on_cap & (disc > 0)] = [-np.sign(r[0]), 0, 0]
            near = np.maximum(near, cap)
            near = np.where((disc > 0) & (near < np.minimum((-b + root) / a, out)), near, np.inf)
    normal = normal / half
    return near, normal / np.maximum(np.linalg.norm(normal, axis=1, keepdims=True), 1e-9)


def render(model, px, black=False, over=3):
    n = px * over
    g = (np.arange(n) + 0.5) / n * 1.16 - 0.58
    x, y = np.meshgrid(g, -g)
    origin = np.stack([x.ravel(), y.ravel(), np.full(n * n, 3.0)], 1)
    best, last, rgba = np.full(n * n, np.inf), np.zeros((n * n, 3)), np.zeros((n * n, 4))
    clash = np.zeros(n * n, bool)
    for part in model["parts"]:
        at, m = VIEW @ np.array(part["cf"][:3]), VIEW @ np.array(part["cf"][3:]).reshape(3, 3)
        t, normal = hit(part, (origin - at) @ m, np.array([0, 0, -1.0]) @ m)
        normal, color = normal @ m.T, np.array(part["color"])
        seen = np.isfinite(t)
        tie = seen & (np.abs(np.where(seen, t, 0) - np.where(np.isfinite(best), best, 9)) < 1e-3)
        tie &= ((normal * last).sum(1) > 0.999) & (np.abs(rgba[:, :3] - color).max(1) > 1)
        near = t < best
        clash = np.where(near, tie, clash | tie)
        shade = np.ones(n * n) if part["neon"] else 0.7 + 0.38 * np.maximum(normal @ LIGHT, 0)
        last[near] = normal[near]
        # raw color first: the tie test above needs it; the shade is kept in alpha until the end
        rgba[near, :3], rgba[near, 3] = color, shade[near]
        best = np.where(near, t, best)
    if not black:
        assert clash.sum() < 12, f"{model['id']}: {clash.sum()} samples show two faces in one plane"
    solid = rgba[:, 3:] > 0
    rgba = np.hstack([np.minimum(rgba[:, :3] * rgba[:, 3:], 255) * (not black), solid * 255.0])
    small = rgba.reshape(px, over, px, over, 4).mean((1, 3))
    small[..., :3] /= np.maximum(small[..., 3:] / 255, 1e-6)
    return Image.fromarray(small.clip(0, 255).astype("uint8"), "RGBA")


def main():
    out = subprocess.run(["lune", "run", "tools/blender/shop_dump.luau"], cwd=ROOT, capture_output=True, text=True)
    assert out.returncode == 0, out.stderr
    models = json.loads(out.stdout)
    sheet = Image.new("RGB", (340 * len(models), 800), "#262B3D")
    draw, font = ImageDraw.Draw(sheet), ImageFont.load_default(18)
    for i, model in enumerate(models):
        x, big, tiny = i * 340 + 20, render(model, 300), render(model, 60)
        left, top, right, bottom = [v / 300 * 1.16 for v in big.getbbox()]
        print(f"{model['id']}: {len(model['parts'])} parts, {right - left:.2f} x {bottom - top:.2f} studs")
        off = max(abs(left + right - 1.16), abs(top + bottom - 1.16)) / 2
        assert off < 0.03, f"{model['id']}: box {left - 0.58:.3f} {0.58 - bottom:.3f} to {right - 0.58:.3f} {0.58 - top:.3f}"
        for j, tile in enumerate((RED, BLUE)):
            y = 20 + j * 320
            draw.rounded_rectangle([x, y, x + 300, y + 300], 24, tile)
            sheet.paste(big, (x, y), big)
            draw.rounded_rectangle([x + j * 75, 670, x + j * 75 + 60, 730], 12, tile)
            sheet.paste(tiny, (x + j * 75, 670), tiny)
        shape = render(model, 64, black=True)
        draw.rectangle([x + 160, 668, x + 224, 732], fill="white")
        sheet.paste(shape, (x + 160, 668), shape)
        draw.text((x, 760), f"{model['id']} ({len(model['parts'])} parts)", "white", font)
    path = ROOT / "out/icons/packs.png"
    path.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(path)
    print(path)


main()
