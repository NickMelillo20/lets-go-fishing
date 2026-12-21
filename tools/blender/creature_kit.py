"""Creature kit: declare animals in a few lines and build them in any body plan, rigged for Visual/Swim.

A batch file (tools/blender/creatures_<batch>.py) imports this module, lists creatures and calls run():

    from creature_kit import creature, run
    BATCH = [creature("PigFish", "quadruped", body="#FF9EC4", belly="#FFE0EC", fin="#FF5FA2",
                      features=["tailfin", "fins", "gills"], snout="pig", ears="flop", tail=None)]
    if __name__ == "__main__":
        run("farm", BATCH)

  blender -b --python tools/blender/creatures_<batch>.py -- [--only A,B] [--preview <folder>] [--swim <folder>] [--no-export]

Writes assets/fish/<batch>.glb and assets/fish/parts/<batch>.json (read by tools/pack_animals.luau).
Coordinates while sculpting are Roblox ones: x right, y up, head at -z. Units are free: run() scales
every creature to its size. The contract for batch authors is creature-kit.md (notes folder).
"""
import json
import math
import os
import re
import sys
from types import SimpleNamespace

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from animals_deep import dragon_head, tentacle  # noqa: E402
from animals_reef import DARK, TOOTH, WHITE, X, gill, limb, pair, skin, smile  # noqa: E402
from mesh_kit import UP, V3, mix, rgb, shade, unit  # noqa: E402

Z = V3(0, 0, 1)
PINK = rgb("#FF8FB0")
BUBBLE = rgb("#BFF0FF")
PLANS = ("fish", "quadruped", "bird", "serpent", "dragon", "skeleton", "humanoid", "tentacled")
TALL = ("humanoid", "tentacled")  # sized by height, the rest by length
SIZE = dict(fish=3.0, quadruped=3.4, bird=3.0, serpent=6.6, dragon=5.6, skeleton=3.6, humanoid=3.3, tentacled=3.2)
DEFAULT_FEATURES = dict(fish=("fins", "tailfin"), serpent=("tailfin",))
FEATURES = ("fins", "dorsal", "pecs", "tailfin", "gills", "frills", "scales", "bubbles", "whiskers", "crest", "glowdots", "horn")
TRI_CAP = 16000


def creature(id, plan, body, belly=None, fin=None, accent=None, iris="#3A2A10", size=None, features=(), extra=None, **opts):
    """One creature. Colors are hex strings. opts are the plan's options (see each plan below)."""
    assert re.fullmatch(r"[A-Z][A-Za-z0-9]+", id), f"{id}: ids are PascalCase letters and digits"
    assert plan in PLANS, f"{id}: unknown plan {plan}"
    bad = [f for f in features if f not in FEATURES]
    assert not bad, f"{id}: unknown features {bad}"
    b = rgb(body)
    return SimpleNamespace(
        id=id,
        plan=plan,
        b=b,
        belly=rgb(belly) if belly else mix(b, WHITE, 0.55),
        f=rgb(fin) if fin else shade(b, 0.8, 1.1, 0.04),
        a=rgb(accent) if accent else rgb(fin) if fin else mix(b, WHITE, 0.3),
        iris=rgb(iris),
        size=size or SIZE[plan],
        features=list(dict.fromkeys([*DEFAULT_FEATURES.get(plan, ()), *features])),
        extra=extra,
        o=opts,
    )


def anchors(**kw):
    """What a plan tells the features. body/head: Surfaces (u 0 = front, angle 90 = back, 0 = right side).
    mouth, tail, crown: (point, direction out). dorsal: u range on body. pec, gill: (u, angle). r: body radius."""
    x = SimpleNamespace(head=None, gill=None, pec=None, dorsal=None, scales=None, crown=None, gill_col=None)
    x.__dict__.update(kw)
    x.head = x.head or x.body
    return x


def along(s, u, ang=90):
    """Unit direction down the body (towards the tail) at u."""
    return unit(s.at(min(u + 0.02, 1), ang)[0] - s.at(max(u - 0.02, 0), ang)[0])


def head_tube(k, c, hc, hr, hl=1.0, squash=1.0):
    """Chunky round head facing -z, as a Surface (eyes and gills sit on it)."""
    y, z = hc[1], hc[2]
    keys = [
        [hc[0], y + 0.04 * hr, z - hr * 1.0 * hl, hr * 0.42, hr * 0.38 * squash],
        [hc[0], y, z - hr * 0.62 * hl, hr * 0.86, hr * 0.84 * squash],
        [hc[0], y, z, hr, hr * squash],
        [hc[0], y - 0.03 * hr, z + hr * 0.6, hr * 0.86, hr * 0.84 * squash],
        [hc[0], y - 0.06 * hr, z + hr * 0.98, hr * 0.32, hr * 0.3 * squash],
    ]
    return k.tube("Body", keys, skin(c.b, c.belly, split=-0.3), 24, 20, side=X)


# ---------------------------------------------------------------- plans


def fish(k, c):
    """opts: tall, wide, long (x1 body), eye (x1), lips ("small", "big", "beak")."""
    o = c.o
    h, w, l = 1.25 * o.get("tall", 1), 0.95 * o.get("wide", 1), 2.4 * o.get("long", 1)
    z, cy = -l / 2, 1.3
    hh = [0.1, 0.36, 0.48, 0.5, 0.42, 0.27, 0.13, 0.1]
    ww = [0.1, 0.38, 0.5, 0.5, 0.42, 0.26, 0.1, 0.05]
    s = k.tube("Body", [[0, cy, z + l * i / 7, w * ww[i], h * hh[i]] for i in range(8)], skin(c.b, c.belly), 48, 24, side=X, square=0.94)
    k.eye(s, 0.17, 26, min(w, h) * 0.2 * o.get("eye", 1), c.iris, lid=shade(c.b, 0.72))
    lips = o.get("lips", "small")
    if lips == "beak":
        k.ball("Body", (0, cy + 0.07, z), (0.3, 0.2, 0.3), rgb("#FFF3D6"), flat=True)
        k.ball("Body", (0, cy - 0.1, z + 0.02), (0.25, 0.16, 0.24), rgb("#E8D8B8"), flat=True)
    else:
        g = 1.5 if lips == "big" else 1
        k.ball("Body", (0, cy + 0.035 * g, z - 0.01), (w * 0.3 * g, 0.1 * g, 0.16 * g), shade(c.b, 0.92))
        k.ball("Body", (0, cy - 0.05 * g, z), (w * 0.26 * g, 0.09 * g, 0.15 * g), mix(c.b, c.belly, 0.4))
        smile(k, s, 0.035, 80, 0.018, 0.07)
    return anchors(body=s, r=h * 0.5, mouth=(V3(0, cy, z), -Z), tail=(V3(0, cy, z + l * 0.95), Z, h * 0.5),
                   dorsal=(0.3, 0.62), pec=(0.33, -25), gill=(0.3, 0), scales=(0.38, 0.8, (-24, -2, 20, 42)),
                   crown=s.at(0.15, 90))


def quadruped(k, c):
    """Farm and land animals. opts: snout (pig, cow, dog, cat, horse, None), ears (flop, point, round, long, None),
    horns (cow, ram, None), tail (curl, tuft, fluffy, None; skipped with the tailfin feature), spots (hex),
    long, fat, head (x1 head size), neck (0..1), legs (x1 leg length), hoof (hex)."""
    o = c.o
    l, h = 2.2 * o.get("long", 1), 1.08 * o.get("fat", 1)
    cy, z0 = 1.4, -l / 2
    rs = [0.34, 0.55, 0.6, 0.58, 0.5, 0.26]
    s = k.tube("Body", [[0, cy + (0.04 if i == 0 else 0), z0 + l * i / 5, h * rs[i] * 1.05, h * rs[i]] for i in range(6)], skin(c.b, c.belly, split=-0.35), 40, 22, side=X)
    neck = o.get("neck", 0.0)
    hr = 0.68 * o.get("head", 1)
    hl = 1.35 if o.get("snout") == "horse" else 1.0
    hc = V3(0, cy + 0.3 + 0.55 * neck, z0 - hr * 0.45 - 0.25 * neck)
    if neck > 0:
        k.tube("Body", [[0, cy + 0.15, z0 + 0.35, 0.42 * h, 0.4 * h], [0, (cy + hc[1]) / 2 + 0.1, (z0 + hc[2]) / 2 + 0.1, 0.34, 0.34], [*(hc + V3(0, -0.1, hr * 0.5)), 0.36, 0.36]], skin(c.b, c.belly, split=-0.35), 12, 16, side=X)
    hs = head_tube(k, c, hc, hr, hl)
    k.eye(hs, 0.34, 32, hr * 0.22, c.iris, lid=shade(c.b, 0.75))
    front = hc + V3(0, -0.18 * hr, -hr * 0.92 * hl)
    snout = o.get("snout", "pig")
    nose = shade(c.belly, 0.75, 1.3)
    if snout == "pig":
        k.tube("Body", [[*(front + V3(0, 0, 0.15)), 0.4 * hr, 0.34 * hr], [*(front - V3(0, 0, 0.12 * hr)), 0.42 * hr, 0.36 * hr], [*(front - V3(0, 0, 0.2 * hr)), 0.38 * hr, 0.32 * hr]], mix(c.b, c.belly, 0.5), 8, 16, side=X)
        pair(lambda sx: k.ball("Body", front + V3(sx * 0.14 * hr, 0, -0.27 * hr), (0.11 * hr, 0.16 * hr, 0.06), DARK, ao=False))
        mouth = front + V3(0, -0.3 * hr, -0.1 * hr)
    elif snout in ("cow", "horse", "dog", "cat"):
        big = {"cow": 1.0, "horse": 0.95, "dog": 0.8, "cat": 0.55}[snout]
        m = front + V3(0, -0.08 * hr, 0.08 * hr)
        if snout == "cat":
            pair(lambda sx: k.ball("Body", m + V3(sx * 0.15 * hr, 0, -0.04), (0.34 * hr, 0.28 * hr, 0.3 * hr), c.belly))
            k.ball("Body", m + V3(0, 0.14 * hr, -0.16 * hr), (0.16 * hr, 0.11 * hr, 0.1 * hr), PINK, ao=False)
        else:
            k.ball("Body", m, (1.05 * hr * big, 0.72 * hr * big, 0.75 * hr * big), c.belly, seg=16, rows=8)
        if snout == "dog":
            k.ball("Body", m + V3(0, 0.2 * hr, -0.36 * hr), (0.3 * hr, 0.2 * hr, 0.2 * hr), DARK, ao=False)
        elif snout in ("cow", "horse"):
            pair(lambda sx: k.ball("Body", m + V3(sx * 0.2 * hr, 0.04 * hr, -0.36 * hr * big), (0.1 * hr, 0.14 * hr, 0.06), shade(nose, 0.5), ao=False))
        mouth = m + V3(0, -0.24 * hr, -0.2 * hr)
    else:
        smile(k, hs, 0.08, 60, 0.03, 0.12)
        mouth = hc + V3(0, -0.3 * hr, -hr)
    if snout:
        k.tube("Body", [[*(mouth + V3(x * 0.2 * hr, 0.06 * hr * x * x, 0)), 0.035 * hr] for x in (-1, -0.5, 0, 0.5, 1)], DARK, 12, 6, ao=False)

    ears = o.get("ears", "flop")
    inner = mix(PINK, c.b, 0.35)

    def ear(sx):
        top = hc + V3(sx * hr * 0.55, hr * 0.72, hr * 0.15)
        if ears == "flop":
            k.ball("Body", top + V3(sx * hr * 0.3, -hr * 0.12, -0.05), (0.62 * hr, 0.74 * hr, 0.16 * hr), shade(c.b, 0.95), V3(sx, 0.5, -0.4), 14, 7)
        elif ears in ("point", "long"):
            ln = 0.85 if ears == "point" else 1.4
            tip = top + V3(sx * 0.18 * hr, hr * ln, 0.05)
            k.cone("Body", top, tip, 0.3 * hr, c.b, 8, flatx=0.55, rings=6)
            k.cone("Body", top + V3(0, 0.04, -0.07 * hr), tip + V3(0, -0.12 * hr, -0.06 * hr), 0.17 * hr, inner, 8, flatx=0.4, rings=6)
        elif ears == "round":
            k.ball("Body", top + V3(0, 0.1 * hr, 0), (0.5 * hr, 0.5 * hr, 0.18 * hr), c.b, V3(0, 0.1, -1), 14, 7)
            k.ball("Body", top + V3(0, 0.1 * hr, -0.06 * hr), (0.3 * hr, 0.3 * hr, 0.1 * hr), inner, V3(0, 0.1, -1), 12, 6, ao=False)

    if ears:
        limb(k, ear, "Ear")
    horns = o.get("horns")
    horn_col = rgb(o.get("horn_col", "#FFF1CC"))
    if horns == "cow":
        pair(lambda sx: k.cone("Fin", hc + V3(sx * hr * 0.55, hr * 0.62, 0.05), hc + V3(sx * hr * 1.15, hr * 1.15, -0.1), 0.15 * hr, horn_col, 8, bend=V3(sx * 0.15 * hr, -0.1 * hr, 0), rings=8))
    elif horns == "ram":
        for sx in (-1, 1):
            pts = [hc + V3(sx * hr * (0.55 + 0.4 * math.sin(t)), hr * (0.55 + 0.35 * math.cos(t)), hr * (0.1 + 0.25 * t / 5)) for t in np.linspace(0, 5, 7)]
            k.tube("Fin", [[*p, 0.2 * hr * (1 - 0.6 * i / 6)] for i, p in enumerate(pts)], lambda u, v, p: mix(horn_col, shade(horn_col, 0.75), u), 24, 9)

    # legs: stubby, with a hoof or paw
    legl, hoof = 0.32 * o.get("legs", 1), rgb(o["hoof"]) if o.get("hoof") else shade(c.b, 0.5)
    foot = cy - 0.55 * h - legl

    def leg(z):
        def f(sx):
            top = V3(sx * 0.34 * h, cy - 0.25 * h, z)
            k.tube("Body", [[*top, 0.25 * h], [*(top + V3(sx * 0.02, -0.3 * h, 0)), 0.23 * h], [sx * 0.36 * h, foot + 0.12, z, 0.22 * h]], shade(c.b, 0.95), 10, 12)
            k.ball("Body", V3(sx * 0.36 * h, foot + 0.07, z - 0.03), (0.5 * h, 0.26 * h, 0.54 * h), hoof, seg=12, rows=6)

        return f

    limb(k, leg(z0 + l * 0.22), "Leg")
    limb(k, leg(z0 + l * 0.78), "Hind")
    tail = o.get("tail", "curl") if "tailfin" not in c.features else None
    t0 = s.at(0.96, 40)[0]
    if tail == "curl":
        pts = [t0 + V3(0.18 * math.sin(t) * 0.6, 0.18 * (1 - math.cos(t)) * 0.6 + 0.05 * t, 0.12 + 0.03 * t) for t in np.linspace(0, 6, 9)]
        k.tube("Body", [[*p, 0.07] for p in pts], shade(c.b, 0.95), 30, 7)
    elif tail == "tuft":
        end = t0 + V3(0, -0.75, 0.25)
        k.tube("Body", [[*t0, 0.07], [*(t0 + V3(0, -0.2, 0.25)), 0.06], [*end, 0.05]], c.b, 12, 7)
        k.ball("Body", end + V3(0, -0.1, 0), (0.24, 0.34, 0.24), shade(c.b, 0.45), seg=10, rows=6)
    elif tail == "fluffy":
        k.tube("Body", [[*t0, 0.16], [*(t0 + V3(0, 0.3, 0.3)), 0.2], [*(t0 + V3(0, 0.7, 0.35)), 0.16], [*(t0 + V3(0, 0.9, 0.2)), 0.05]], lambda u, v, p: mix(c.b, c.belly, u), 16, 10)
    if o.get("spots"):
        sp = rgb(o["spots"])
        for i in range(9):
            u, q = 0.15 + 0.7 * k.r.random(), -10 + 120 * k.r.random()
            p, n = s.at(u, q if i % 2 else 180 - q)
            r = 0.26 + 0.16 * k.r.random()
            k.ball("Body", p, (r * 1.3, r, 0.08), sp, n, 12, 5)
    return anchors(body=s, head=hs, r=0.56 * h, mouth=(mouth, -Z), tail=(s.at(0.97, 0)[0] + V3(0, 0.1, 0), Z, 0.55 * h),
                   dorsal=(0.2, 0.62), pec=(0.3, -30), gill=(0.72, 0), scales=(0.3, 0.85, (-15, 8, 32, 56)),
                   crown=(hc + V3(0, hr * 0.92, -0.1 * hr), UP))


def bird(k, c):
    """opts: beak (short, duck, hook, long), crest (bool), beak_col (hex), long (x1), neck (0..1)."""
    o = c.o
    l, cy = 2.0 * o.get("long", 1), 1.3
    z0 = -l / 2
    rs = [0.22, 0.5, 0.6, 0.55, 0.36, 0.12]
    s = k.tube("Body", [[0, cy, z0 + l * i / 5, rs[i] * 1.0, rs[i] * 0.95] for i in range(6)], skin(c.b, c.belly, split=-0.3), 36, 22, side=X)
    neck, hr = o.get("neck", 0.0), 0.5
    hc = V3(0, cy + 0.55 + 0.6 * neck, z0 + 0.05 - 0.2 * neck)
    if neck > 0:
        k.tube("Body", [[0, cy + 0.2, z0 + 0.3, 0.3], [0, (cy + hc[1]) / 2, z0 - 0.05, 0.2], [*(hc + V3(0, -0.2, 0.1)), 0.24]], c.b, 12, 12)
    hs = head_tube(k, c, hc, hr, 0.9)
    k.eye(hs, 0.36, 30, hr * 0.24, c.iris, lid=shade(c.b, 0.75))
    bc = rgb(o.get("beak_col", "#FFB43A"))
    tip0 = hc + V3(0, -0.06, -hr * 0.8)
    beak = o.get("beak", "short")
    if beak == "duck":
        k.ball("Body", tip0 + V3(0, 0.02, -0.26), (0.5, 0.14, 0.62), bc, seg=14, rows=6)
        k.ball("Body", tip0 + V3(0, -0.1, -0.22), (0.44, 0.1, 0.54), shade(bc, 0.8), seg=14, rows=6)
        mouth = tip0 + V3(0, -0.05, -0.5)
    else:
        ln = {"short": 0.45, "hook": 0.5, "long": 1.0}[beak]
        bend = V3(0, -0.12, 0) if beak == "hook" else None
        k.cone("Body", tip0 + V3(0, 0.05, 0.05), tip0 + V3(0, -0.04 - (0.16 if beak == "hook" else 0), -ln), 0.16, bc, 8, bend=bend, rings=7)
        k.cone("Body", tip0 + V3(0, -0.06, 0.05), tip0 + V3(0, -0.1, -ln * 0.75), 0.1, shade(bc, 0.8), 8)
        mouth = tip0 + V3(0, -0.05, -ln)
    if o.get("crest"):
        for i in range(3):
            base = hc + V3(0, hr * 0.85, 0.1 * hr * (i - 1))
            k.cone("Fin", base, base + V3(0, 0.45 - 0.1 * abs(i - 1), 0.25 + 0.12 * i), 0.09, c.a, 6, bend=V3(0, 0.05, 0.05), rings=6)

    def wing(sx):
        root = [s.at(0.25, 180 - 35 if sx < 0 else 35)[0], s.at(0.62, 180 - 35 if sx < 0 else 35)[0]]
        tip = [[sx * 1.35, cy + 0.45, z0 + l * 0.3], [sx * 1.55, cy + 0.25, z0 + l * 0.62], [sx * 0.95, cy + 0.12, z0 + l * 0.86]]
        k.fin("Fin", root, tip, 0.16, c.b, c.f, 4, 0.22)

    limb(k, wing, "Wing")
    if "tailfin" not in c.features:
        e = s.at(0.98, 90)[0]
        k.fin("Fin", [e + V3(-0.12, 0, -0.1), e + V3(0.12, 0, -0.1)], [e + V3(-0.42, 0.18, 0.5), e + V3(0, 0.22, 0.62), e + V3(0.42, 0.18, 0.5)], 0.12, c.b, c.f, 3, 0.25)
    pair(lambda sx: k.ball("Body", V3(sx * 0.2, cy - 0.58, 0.05), (0.2, 0.14, 0.32), bc, seg=10, rows=5))
    return anchors(body=s, head=hs, r=0.55, mouth=(mouth, -Z), tail=(s.at(0.97, 0)[0], Z, 0.5), dorsal=(0.3, 0.7),
                   pec=(0.42, -45), gill=(0.74, 0), scales=(0.3, 0.85, (-30, -8, 14)), crown=(hc + V3(0, hr * 0.95, 0), UP))


def serpent(k, c):
    """Sea serpent, eel or snake. opts: head (dragon, snake), wiggle (x1), thick (x1)."""
    o = c.o
    cy, keys, th, wig = 1.5, [], o.get("thick", 1), o.get("wiggle", 1)
    for j in range(12):
        u = j / 11
        r = (0.36 * (1 - 0.1 * abs(u - 0.2)) * (1 - 0.85 * smoothstep(0.45, 1, u)) + 0.03) * th
        keys.append([0.5 * wig * math.sin(u * 9.2) * smoothstep(0, 0.2, u), cy + 0.28 * wig * math.sin(u * 8 + 0.6) * smoothstep(0, 0.15, u), -2.1 + 5.5 * u, r, r])
    s = k.tube("Body", keys, skin(c.b, c.belly), 72, 18)
    if o.get("head", "dragon") == "dragon":
        dragon_head(k, keys[0], -2.05, c.b, c.belly, c.f, c.iris)
        hs, mouth, crown = s, V3(keys[0][0], cy - 0.1, -3.3), (V3(keys[0][0], cy + 0.45, -2.5), UP)
    else:
        hc, hr = V3(keys[0][0], keys[0][1] + 0.05, -2.2), 0.52 * th
        hs = head_tube(k, c, hc, hr, 1.15, 0.8)
        k.eye(hs, 0.3, 38, hr * 0.24, c.iris, lid=shade(c.b, 0.7))
        smile(k, hs, 0.05, 70, 0.03 * th, 0.1)
        mouth, crown = hc + V3(0, -0.1, -hr * 1.1), (hc + V3(0, hr * 0.78, 0), UP)
    for j in range(13):  # belly bands
        u = 0.08 + j * 0.065
        k.line("Body", s, [(u, -130), (u - 0.004, -90), (u, -50)], 0.035 * th, shade(c.belly, 0.85), 6, 8)
    e = V3(*keys[-1][:3])
    return anchors(body=s, head=hs, r=0.36 * th, mouth=(mouth, -Z), tail=(e, unit(e - V3(*keys[-2][:3])), 0.6),
                   dorsal=(0.12, 0.8), pec=(0.14, -20), gill=(0.75, 0) if hs is not s else (0.12, 0),
                   scales=(0.08, 0.86, (-5, 24, 52)), crown=crown)


def dragon(k, c):
    """Four legs, bat wings, long tail. opts: wings (bool, default on), spikes (bool, default on), legs (x1)."""
    o = c.o
    cy = 1.5
    rs = [0.36, 0.55, 0.6, 0.52, 0.38, 0.24, 0.14, 0.07]
    keys = [[0.25 * math.sin(i * 0.9) * (i / 7) ** 2, cy + 0.25 * (i / 7) ** 2, -1.2 + 3.8 * i / 7, rs[i] * 1.05, rs[i]] for i in range(8)]
    s = k.tube("Body", keys, skin(c.b, c.belly, split=-0.3), 60, 20)
    neck = [[0, cy + 0.15, -1.0, 0.36], [0, cy + 0.55, -1.4, 0.28], [0, cy + 0.85, -1.55, 0.27]]
    k.tube("Body", neck, skin(c.b, c.belly), 14, 16)
    hp = V3(0, cy + 0.95, -1.45)
    dragon_head(k, hp, -1.7, c.b, c.belly, c.f, c.iris)
    for j in range(10):  # belly plates
        u = 0.05 + j * 0.07
        k.line("Body", s, [(u, -130), (u - 0.004, -90), (u, -50)], 0.04, shade(c.belly, 0.85), 6, 8)
    if o.get("spikes", True):
        for j in range(9):
            u = 0.08 + j * 0.095
            p, n = s.at(u, 90)
            k.crystal("Fin", p, n + V3(0, 0, 0.5), 0.36 * (1 - 0.55 * u), 0.1 * (1 - 0.4 * u), c.a)
    legl = 0.55 * o.get("legs", 1)

    def leg(z, front):
        def f(sx):
            top = V3(sx * 0.4, cy - 0.15, z)
            knee = top + V3(sx * 0.12, -0.35, 0.18 if not front else -0.05)
            foot = V3(sx * 0.5, cy - 0.55 - legl, z - 0.05)
            k.tube("Body", [[*top, 0.24], [*knee, 0.2], [*foot, 0.15]], skin(c.b, c.belly, split=0.4), 12, 12)
            k.ball("Body", foot + V3(0, -0.04, -0.05), (0.38, 0.2, 0.44), shade(c.b, 0.8), seg=12, rows=6)
            for t in (-1, 0, 1):
                b0 = foot + V3(t * 0.11, -0.06, -0.24)
                k.cone("Body", b0, b0 + V3(t * 0.03, -0.06, -0.12), 0.06, TOOTH, 5, flat=True, ao=False)

        return f

    limb(k, leg(-0.75, True), "Leg")
    limb(k, leg(0.55, False), "Hind")
    if o.get("wings", True):

        def wing(sx):
            sh = V3(sx * 0.32, cy + 0.42, -0.6)
            tips = [V3(sx * 1.9, cy + 1.5, -0.35), V3(sx * 2.3, cy + 0.95, 0.2), V3(sx * 1.75, cy + 0.45, 0.65)]
            k.fin("Fin", [sh, sh + V3(0, -0.05, 0.75)], tips, 0.1, c.f, mix(c.f, c.belly, 0.45), 3, 0.38)
            elbow = sh + V3(sx * 0.9, 0.75, -0.25)
            k.tube("Fin", [[*sh, 0.11], [*elbow, 0.09], [*tips[0], 0.04]], shade(c.b, 0.85), 12, 8)
            for t in tips[1:]:
                k.tube("Fin", [[*elbow, 0.07], [*((elbow + t) / 2), 0.055], [*t, 0.03]], shade(c.b, 0.85), 8, 6)

        limb(k, wing, "Wing")
    e = V3(*keys[-1][:3])
    if "tailfin" not in c.features:  # spade
        k.fin("Fin", [e + V3(0, 0.08, -0.25), e], [e + V3(0, 0.42, 0.2), e + V3(0, 0, 0.55), e + V3(0, -0.42, 0.2)], 0.1, c.a, mix(c.a, WHITE, 0.3), 0, 0.0, nu=9)
    return anchors(body=s, r=0.58, mouth=(hp + V3(0, -0.2, -1.4), -Z), tail=(e, unit(e - V3(*keys[-2][:3])), 0.6),
                   dorsal=(0.15, 0.7), pec=(0.12, -30), gill=(0.07, 10), scales=(0.12, 0.8, (-20, 5, 30, 55)),
                   crown=(hp + V3(0, 0.45, -0.6), UP))


def skeleton(k, c):
    """Bones. body = bone color (cream, never pure white), accent = eye glow. opts: kind (fish, beast), horns (bool)."""
    o, bone = c.o, c.b
    cy, beast = 1.4, o.get("kind", "fish") == "beast"
    dark = shade(bone, 0.6)
    if beast:
        skull = [[0, cy + 0.45, -2.05, 0.18, 0.15], [0, cy + 0.48, -1.75, 0.3, 0.26], [0, cy + 0.55, -1.35, 0.46, 0.44], [0, cy + 0.5, -1.0, 0.42, 0.4], [0, cy + 0.42, -0.8, 0.2, 0.2]]
    else:
        skull = [[0, cy + 0.02, -1.75, 0.16, 0.16], [0, cy + 0.05, -1.5, 0.4, 0.44], [0, cy + 0.08, -1.1, 0.55, 0.6], [0, cy + 0.04, -0.75, 0.48, 0.52], [0, cy, -0.5, 0.18, 0.2]]
    hs = k.tube("Body", skull, lambda u, v, p: mix(bone, dark, max(0.0, -v) * 0.35), 26, 20, side=X)
    for sg in (0, 1):  # sockets with glowing pupils
        p, n = hs.at(0.4, 180 - 30 if sg else 30)
        k.ball("Body", p - n * 0.04, (0.36, 0.36, 0.14), V3(0.08, 0.05, 0.1), n, 14, 6, ao=False)
        k.ball("Glow", p + n * 0.02, (0.17, 0.17, 0.1), c.a, n, 10, 5, ao=False)
    k.grin(hs, dark, 0.08, 66, 0.12, 0.06, 10, 0.1)
    if o.get("horns", beast):
        for sx in (-1, 1):
            b0 = V3(sx * 0.3, skull[2][1] + 0.35, skull[2][2] + 0.1)
            k.tube("Fin", [[*b0, 0.12], [*(b0 + V3(sx * 0.35, 0.3, 0.15)), 0.09], [*(b0 + V3(sx * 0.4, 0.62, 0.45)), 0.02]], dark, 14, 8)
    z1 = 1.7 if beast else 1.45
    z0 = skull[-1][2]
    ridge = lambda u: 0.72 + 0.4 * abs(math.cos(u * math.pi * 7))
    sp = k.tube("Body", [[0, cy + (0.35 if beast else 0), z0, 0.16], [0, cy + (0.4 if beast else 0.04), (z0 + z1) / 2, 0.14], [0, cy + (0.25 if beast else 0), z1, 0.07]], bone, 48, 10, ridge=ridge)
    ribs = 6 if beast else 5
    for i in range(ribs):
        z, ln = z0 + 0.2 + i * 0.22, 1 - 0.1 * i
        y = cy + (0.38 if beast else 0.02)
        pair(lambda sx: k.tube("Body", [[0, y, z, 0.08], [sx * 0.42 * ln, y - 0.05, z + 0.04, 0.08], [sx * 0.5 * ln, y - 0.4 * ln, z + 0.08, 0.075], [sx * 0.18 * ln, y - 0.75 * ln, z + 0.12, 0.05]], bone, 14, 8))
    if beast:
        k.ball("Body", V3(0, cy + 0.3, z0 + 1.55), (0.7, 0.35, 0.45), bone, seg=12, rows=6)

        def leg(z):
            def f(sx):
                top, knee, foot = V3(sx * 0.32, cy + 0.25, z), V3(sx * 0.42, cy - 0.3, z + 0.1), V3(sx * 0.42, cy - 0.85, z - 0.05)
                k.tube("Body", [[*top, 0.1], [*knee, 0.08]], bone, 6, 8)
                k.ball("Body", knee, (0.2, 0.2, 0.2), bone, seg=10, rows=6)
                k.tube("Body", [[*knee, 0.08], [*foot, 0.07]], bone, 6, 8)
                k.ball("Body", foot, (0.3, 0.14, 0.36), bone, seg=10, rows=5)

            return f

        limb(k, leg(z0 + 0.35), "Leg")
        limb(k, leg(z0 + 1.55), "Hind")
    else:
        for i in range(4):  # spines on top
            p = V3(0, cy + 0.1, z0 + 0.3 + i * 0.25)
            k.cone("Fin", p, p + V3(0, 0.42 - 0.06 * i, 0.15), 0.06, bone, 5)
    e = V3(0, cy + (0.25 if beast else 0), z1)
    if not beast and "tailfin" not in c.features:
        for sy in (-1, 1):
            k.fin("Fin", [e + V3(0, sy * 0.08, -0.1), e], [e + V3(0, sy * 0.62, 0.55), e + V3(0, sy * 0.35, 0.42), e + V3(0, sy * 0.05, 0.25)], 0.1, bone, dark, 4, 0.2)
    return anchors(body=sp, head=hs, r=0.5, mouth=(V3(0, skull[0][1], skull[0][2]), -Z), tail=(e, Z, 0.55),
                   dorsal=(0.1, 0.55), pec=(0.06, -10), gill=(0.72, 0), scales=(0.2, 0.8, (-20, 20)),
                   crown=(V3(0, skull[2][1] + skull[2][4], skull[2][2]), UP))


def humanoid(k, c):
    """Upright: merfolk, golems, sea folk. opts: lower (tail, legs), rocky (bool), bulky (x1 arms), crown (bool), hair (hex)."""
    o = c.o
    bulk = o.get("bulky", 1.0)
    torso = [[0, 2.6, 0, 0.32, 0.28], [0, 2.4, 0, 0.56 * bulk, 0.42], [0, 2.0, 0, 0.5 * bulk, 0.4], [0, 1.6, 0, 0.42, 0.36], [0, 1.35, 0, 0.42, 0.36]]
    s = k.tube("Body", torso, skin(c.b, c.belly, split=0.1), 30, 20, side=X)
    hc, hr = V3(0, 3.08, -0.04), 0.58
    hs = head_tube(k, c, hc, hr, 0.8)
    k.eye(hs, 0.24, 30, hr * 0.24, c.iris, lid=shade(c.b, 0.75))
    smile(k, hs, 0.08, 55, 0.03, 0.08)
    if o.get("hair"):
        hcol = rgb(o["hair"])
        k.ball("Fin", hc + V3(0, 0.12, 0.12), (hr * 2.1, hr * 1.9, hr * 1.9), hcol, seg=18, rows=9)
        k.tube("Fin", [[*(hc + V3(0, 0, hr * 0.8)), 0.3], [*(hc + V3(0, -0.6, hr * 1.1)), 0.24], [*(hc + V3(0, -1.1, hr * 1.0)), 0.08]], hcol, 14, 10)
    if o.get("crown"):
        for i in range(5):
            q = math.radians(-60 + 30 * i)
            b0 = hc + V3(math.sin(q) * hr * 0.75, hr * 0.78, math.cos(q) * hr * 0.2 - 0.05)
            k.crystal("Glow" if i % 2 == 0 else "Fin", b0, V3(math.sin(q) * 0.3, 1, 0), 0.45 - 0.08 * abs(i - 2), 0.08, c.a)

    def arm(sx):
        sh = V3(sx * 0.46 * bulk, 2.38, 0)
        hand = V3(sx * 0.95 * bulk, 1.55, -0.2)
        r = 0.16 * bulk
        k.tube("Body", [[*sh, r * 1.1], [*(sh + V3(sx * 0.25, -0.45, -0.05)), r], [*hand, r * 0.9]], skin(c.b, c.belly, split=0.6), 12, 12)
        k.ball("Body", hand + V3(0, -0.12, 0), (r * 2.6, r * 2.4, r * 2.6), shade(c.b, 0.92), seg=12, rows=7)

    limb(k, arm, "Hand")
    if o.get("lower", "tail") == "tail":
        tail = [[0, 1.4, 0, 0.42, 0.36], [0, 0.95, 0.08, 0.34, 0.3], [0, 0.6, 0.3, 0.22, 0.2], [0, 0.42, 0.62, 0.12, 0.11]]
        ts = k.tube("Body", tail, skin(c.f, mix(c.f, c.belly, 0.5)), 28, 18, side=X)
        k.scales(ts, shade(c.f, 1.12), 0.1, 0.85, 6, (-40, -10, 20, 50), 0.12, 0.025)
        e, d = V3(0, 0.4, 0.68), unit(V3(0, -0.25, 1))
    else:
        def leg(sx):
            top = V3(sx * 0.24, 1.4, 0)
            k.tube("Body", [[*top, 0.22 * bulk], [*(top + V3(0, -0.5, 0)), 0.2 * bulk], [sx * 0.26, 0.42, 0, 0.21 * bulk]], c.b, 10, 12)
            k.ball("Body", V3(sx * 0.27, 0.32, -0.08), (0.5 * bulk, 0.26, 0.6 * bulk), shade(c.b, 0.7), seg=12, rows=6)

        limb(k, leg, "Leg")
        e, d = V3(0, 1.4, 0.35), unit(V3(0, -0.4, 1))
    if o.get("rocky"):
        for i in range(10):
            p, n = s.at(0.1 + 0.8 * k.r.random(), 360 * k.r.random())
            k.plate("Body", p, n, UP, 0.24, 0.2, 0.07, shade(c.b, 0.8 + 0.3 * k.r.random()), 5)
        k.cracks(s, c.a, 4, 0.03, 0.15, 0.85)
    return anchors(body=s, head=hs, r=0.45, mouth=(hc + V3(0, -0.25, -hr), -Z), tail=(e, d, 0.6), dorsal=(0.1, 0.7),
                   pec=(0.55, 0), gill=(0.72, 0), scales=(0.15, 0.9, (-60, -30, 0, 30)), crown=(hc + V3(0, hr * 0.92, 0), UP))


def tentacled(k, c):
    """Octopus-like head and arms. opts: arms (4..8), maw (bool, a toothy kraken mouth), tall (x1 head)."""
    o = c.o
    t = o.get("tall", 1.0)
    head = [[0, 1.2 + 1.8 * t, 0.42, 0.22, 0.24], [0, 1.2 + 1.5 * t, 0.3, 0.62, 0.66], [0, 1.2 + 1.05 * t, 0.16, 0.74, 0.78], [0, 1.8, 0.0, 0.58, 0.6], [0, 1.45, -0.06, 0.56, 0.56], [0, 1.2, -0.02, 0.5, 0.5]]
    s = k.tube("Body", head, lambda u, v, p: mix(mix(c.b, shade(c.b, 1.15, 0.85), smoothstep(2.0, 2.9, p[1])), shade(c.b, 0.62), smoothstep(0.0, 0.9, v) * 0.8), 34, 24, side=X)
    pair(lambda sx: k.eyeball(V3(sx * 0.4, 1.78, -0.42), V3(sx * 0.65, 0.1, -1), 0.21, c.iris, False, shade(c.b, 0.75)))
    if o.get("maw"):
        k.maw((0, 1.4, -0.66), (0, 0, -1), 0.24, 0.11, 0.16, shade(c.b, 0.7), 8, 0.1, smile=0.06)
    else:
        k.tube("Body", [[-0.16, 1.5, -0.6, 0.02], [0, 1.43, -0.63, 0.035], [0.16, 1.5, -0.6, 0.02]], DARK, 10, 6, ao=False)
    arms = o.get("arms", 8)
    assert 2 <= arms <= 8
    for n in range(arms):
        q = math.radians(180 / arms + n * 360 / arms)
        d, sd = V3(math.cos(q), 0, math.sin(q)), V3(-math.sin(q), 0, math.cos(q)) * 0.16 * (-1) ** n
        curl = 0.25 + 0.22 * ((n * 3) % 4) / 3
        k.tag = f"Arm{n}"
        tentacle(k, [d * 0.3 + UP * 1.22, d * 0.72 + UP * 0.94, d * 1.08 + sd + UP * 0.7, d * 1.42 + sd * 2 + UP * 0.78, d * 1.6 + sd * 3.2 + UP * (0.8 + curl), d * 1.42 + sd * 3.8 + UP * (1.0 + curl)], 0.27, c.b, c.belly)
        k.tag = None
        q += math.pi / arms
        k.ball("Body", V3(math.cos(q) * 0.5, 1.08, math.sin(q) * 0.5), (0.5, 0.2, 0.5), shade(c.b, 0.8), seg=10, rows=6)
    return anchors(body=s, r=0.6, mouth=(V3(0, 1.4, -0.7), -Z), tail=(V3(0, 1.2 + 1.7 * t, 0.5), unit(V3(0, 0.4, 1)), 0.5),
                   dorsal=(0.12, 0.5), pec=(0.55, 0), gill=(0.62, 10), scales=(0.2, 0.7, (20, 60, 120, 160)),
                   crown=(V3(0, 1.2 + 1.85 * t, 0.4), UP))


def smoothstep(a, b, x):
    t = min(max((x - a) / (b - a), 0), 1)
    return t * t * (3 - 2 * t)


# ---------------------------------------------------------------- fish features


def f_dorsal(k, c, x):
    s, (u0, u1), n = x.body, x.dorsal, 7
    root, tip = [], []
    for i in range(n):
        u = u0 + (u1 - u0) * i / (n - 1)
        p, nn = s.at(u, 90)
        bump = math.sin(math.pi * (i / (n - 1)) ** 0.8)
        root.append(p - nn * 0.03 * x.r)
        tip.append(p + nn * x.r * (0.25 + 0.75 * bump) + along(s, u) * x.r * 0.5 * bump)
    k.fin("Fin", root, tip, 0.22 * x.r, mix(c.b, c.f, 0.5), shade(c.f, 1.2), 4, 0.14)


def f_pecs(k, c, x):
    s, (u, ang) = x.body, x.pec

    def fin(sx):
        p, n = s.at(u, ang if sx > 0 else 180 - ang)
        d = along(s, u, ang if sx > 0 else 180 - ang)
        r = x.r
        k.fin("Fin", [p - d * 0.18 * r, p + d * 0.18 * r], [p + n * 0.75 * r - d * 0.05 * r - UP * 0.1 * r, p + n * 0.95 * r + d * 0.45 * r, p + n * 0.5 * r + d * 0.6 * r], 0.2 * r, mix(c.b, c.f, 0.5), shade(c.f, 1.2), 4, 0.12)

    limb(k, fin)


def f_tailfin(k, c, x):
    p, d, sz = x.tail
    up = UP - d * np.dot(UP, d)
    up = unit(up) if np.linalg.norm(up) > 0.2 else Z
    for sy in (-1, 1):
        tip = [p + up * sy * sz * 0.95 + d * sz * 1.0, p + up * sy * sz * 0.55 + d * sz * 0.75, p + up * sy * 0.06 * sz + d * sz * 0.4]
        k.fin("Fin", [p + up * sy * 0.2 * sz - d * 0.12 * sz, p], tip, 0.2 * sz, mix(c.b, c.f, 0.5), shade(c.f, 1.25), 5, 0.08)


def f_gills(k, c, x):
    u, _ = x.gill
    col = x.gill_col if x.gill_col is not None else shade(c.b, 0.5)
    for i in range(3):
        gill(k, x.head, u + i * 0.055, col, 0.04 * x.r, 34 - 4 * i)


def f_frills(k, c, x):
    """Axolotl gill stalks: three soft feathery branches behind each cheek."""
    u, _ = x.gill
    for sx in (-1, 1):
        p, n = x.head.at(u, 180 - 20 if sx < 0 else 20)
        for i in range(3):
            d = unit(n * 0.8 + UP * (0.9 - 0.6 * i) + Z * 0.6)
            ln = x.r * (0.95 - 0.12 * abs(i - 1))
            keys = [[*p, 0.11 * x.r], [*(p + d * ln * 0.5 + UP * 0.08 * x.r), 0.1 * x.r], [*(p + d * ln + Z * 0.15 * x.r), 0.07 * x.r]]
            k.tube("Fin", keys, lambda uu, v, q: mix(c.a, mix(c.a, WHITE, 0.35), uu), 12, 8)
            for j in range(3):
                q = p + d * ln * (0.45 + 0.25 * j)
                k.ball("Fin", q + UP * 0.07 * x.r, (0.2 * x.r, 0.13 * x.r, 0.2 * x.r), mix(c.a, WHITE, 0.25), seg=8, rows=5)


def f_scales(k, c, x):
    u0, u1, angs = x.scales
    k.scales(x.body, shade(c.b, 1.12), u0, u1, 7, angs, 0.2 * x.r, 0.035 * x.r)


def f_bubbles(k, c, x):
    p, d = x.mouth
    for i, r in enumerate((0.34, 0.25, 0.18)):
        q = p + d * x.r * (0.35 + 0.15 * i) + UP * x.r * (0.35 + 0.55 * i) + V3(0.12 * (-1) ** i, 0, 0) * x.r
        k.ball("Eye", q, (r * x.r,) * 3, BUBBLE, seg=10, rows=6, ao=False)
        k.ball("Eye", q + V3(0.2, 0.25, -0.3) * r * x.r, (0.3 * r * x.r,) * 3, WHITE, seg=6, rows=4, ao=False)


def f_whiskers(k, c, x):
    p, d = x.mouth
    for sx in (-1, 1):
        b0 = p + V3(sx * 0.2 * x.r, 0.05 * x.r, 0)
        keys = [[*b0, 0.07 * x.r], [*(b0 + V3(sx * 0.45, -0.25, 0.15) * x.r), 0.06 * x.r], [*(b0 + V3(sx * 0.7, -0.75, 0.35) * x.r), 0.03 * x.r]]
        k.tube("Fin", keys, mix(c.f, c.belly, 0.3), 12, 7)


def f_crest(k, c, x):
    s, (u0, u1) = x.body, x.dorsal
    for i in range(6):
        u = u0 + (u1 - u0) * i / 5
        p, n = s.at(u, 90)
        k.crystal("Fin", p, n + along(s, u) * 0.4, x.r * (0.6 - 0.05 * i), 0.15 * x.r, c.a)


def f_glowdots(k, c, x):
    u0, u1, _ = x.scales
    for i in range(6):
        for sg in (0, 1):
            p, n = x.body.at(u0 + (u1 - u0) * i / 5, 180 + 35 if sg else -35)
            k.ball("Glow", p, (0.2 * x.r, 0.2 * x.r, 0.1 * x.r), c.a, n, 8, 5, ao=False)


def f_horn(k, c, x):
    p, n = x.crown
    k.crystal("Glow", p, unit(np.asarray(n) - Z * 0.35), x.r * 1.1, 0.2 * x.r, c.a)


FEATURE_FN = dict(dorsal=f_dorsal, pecs=f_pecs, tailfin=f_tailfin, gills=f_gills, frills=f_frills, scales=f_scales,
                  bubbles=f_bubbles, whiskers=f_whiskers, crest=f_crest, glowdots=f_glowdots, horn=f_horn)


def sculpt(k, c):
    x = globals()[c.plan](k, c)
    for f in c.features:
        for g in ("dorsal", "pecs") if f == "fins" else (f,):
            FEATURE_FN[g](k, c, x)
    if c.extra:
        c.extra(k, c, x)


# ---------------------------------------------------------------- build and export


def run(batch, creatures):
    import bpy  # noqa: F401  (only inside Blender)

    import build_animals as ba

    assert re.fullmatch(r"[a-z][a-z0-9_]*", batch), "batch names are lower_snake_case"
    args = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    opt = lambda name: args[args.index(name) + 1] if name in args else None
    only = opt("--only").split(",") if opt("--only") else None
    ids = [c.id for c in creatures]
    assert len(ids) == len(set(ids)), "duplicate ids"
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats = ba.materials()
    parts, groups = {}, []
    for c in creatures:
        if only and c.id not in only:
            continue
        if getattr(c, "look", None):  # an original animal: its own sculpt and fit (see creatures_kept.py)
            objs, info, arm, rig = ba.build(c.look)
        else:
            fit = (0.3, 0.3 + c.size, c.size, True) if c.plan in TALL else (0.5, 2.3, c.size, False)
            objs, info, arm, rig = ba.build(dict(id=c.id, plan=c.plan), lambda kit, c=c: sculpt(kit, c), fit)
        for o in objs:
            o.data.materials.append(mats[o.name.split("_")[1]])
        tris = sum(p["tris"] for p in info.values())
        assert tris <= TRI_CAP, f"{c.id}: {tris} triangles, the cap is {TRI_CAP}"
        bones = {n: [parent, [round(float(v), 3) for v in pos]] for n, (parent, pos) in rig.bones.items()}
        parts[c.id] = dict(parts=info, bones=bones)
        groups.append((objs, info, arm, rig))
        print("BUILT", c.id, tris, "tris", len(bones), "bones", flush=True)
    if opt("--preview"):
        for i in range(0, len(groups), 16):
            ba.render(groups[i : i + 16], os.path.join(opt("--preview"), f"{batch}_{i // 16 + 1}.png"), 4)
    if opt("--swim"):
        ba.swim_sheet(groups, os.path.join(opt("--swim"), f"{batch}_swim.png"))
    if only or "--no-export" in args:
        return
    folder = os.path.join(ba.OUT, "parts")
    os.makedirs(folder, exist_ok=True)
    with open(os.path.join(folder, f"{batch}.json"), "w", encoding="utf-8", newline="\n") as fh:
        json.dump(parts, fh, indent=1)
    ba.export(groups, os.path.join(ba.OUT, f"{batch}.glb"))
    print(f"WROTE assets/fish/{batch}.glb and assets/fish/parts/{batch}.json ({len(groups)} creatures)", flush=True)
