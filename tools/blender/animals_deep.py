"""Sculpt functions: serpent, eel, octopus, turtle, jelly, squid, whale, angler."""
import math

from animals_reef import DARK, TOOTH, WHITE, X, limb, mirror, pair, side_pt, skin, smile
from mesh_kit import UP, V3, curve, mix, rgb, shade, smooth, unit

import numpy as np

BACK = V3(0, 0, 1)


def dragon_head(k, p, z, b, a, f, iris):
    """Dragon head facing -z; p is the neck joint, z where the skull starts."""
    x0, y = p[0], p[1]
    P = lambda x, dy, dz: V3(x0 + x, y + dy, z + dz)
    k.tube("Body", [[*P(0, 0, 0.1), 0.34, 0.34], [*P(0, 0.08, -0.28), 0.44, 0.4], [*P(0, 0.06, -0.62), 0.36, 0.28], [*P(0, 0.04, -1.0), 0.27, 0.17], [*P(0, 0.04, -1.24), 0.19, 0.1]][::-1], skin(b, a), 24, 20, side=X, square=0.85)
    k.tube("Body", [[*P(0, -0.2, -0.2), 0.3, 0.12], [*P(0, -0.3, -0.65), 0.25, 0.1], [*P(0, -0.32, -1.1), 0.13, 0.06]][::-1], skin(shade(b, 0.85), a), 12, 14, side=X)
    k.ball("Body", P(0, -0.17, -0.72), (0.4, 0.16, 0.75), V3(0.25, 0.02, 0.08), ao=False)
    for sx in (-1, 1):
        for n in range(5):
            zz, x, ln = -1.14 + 0.13 * n, sx * (0.14 + 0.025 * n), 0.2 if n == 0 else 0.11
            k.cone("Body", P(x, -0.05, zz), P(x, -0.05 - ln, zz - 0.01), 0.032, TOOTH, 4, flat=True, ao=False)
            k.cone("Body", P(x * 0.95, -0.27, zz + 0.05), P(x * 0.95, -0.27 + ln * 0.8, zz + 0.04), 0.028, TOOTH, 4, flat=True, ao=False)
        k.eyeball(P(sx * 0.36, 0.22, -0.46), V3(sx, 0.25, -0.9), 0.125, iris, True, shade(b, 0.6))
        k.tube("Body", [[*P(sx * 0.18, 0.36, -0.72), 0.05], [*P(sx * 0.34, 0.42, -0.45), 0.08], [*P(sx * 0.42, 0.48, -0.15), 0.04]], shade(b, 0.6), 8, 7)
        k.tube("Fin", [[*P(sx * 0.24, 0.38, -0.15), 0.1], [*P(sx * 0.38, 0.72, 0.18), 0.075], [*P(sx * 0.34, 0.95, 0.62), 0.015]], lambda u, v, q: mix(shade(f, 0.75), mix(f, WHITE, 0.3), u), 12, 7)
        k.ball("Body", P(sx * 0.09, 0.13, -1.2), (0.07, 0.06, 0.05), DARK, ao=False)
        whisker = [[*P(sx * 0.18, 0, -1.12), 0.028], [*P(sx * 0.5, 0.1, -1.02), 0.024], [*P(sx * 0.68, -0.1, -0.6), 0.018], [*P(sx * 0.82, 0.12, -0.3), 0.008]]
        k.tube("Glow", whisker, a, 14, 5, ao=False)
        o = P(sx * 0.34, 0, -0.08)
        k.fin("Fin", [o + UP * 0.24, o - UP * 0.24], [o + V3(sx * 0.34, 0.5, 0.5), o + V3(sx * 0.5, 0.02, 0.62), o + V3(sx * 0.3, -0.4, 0.45)], 0.12, b, f, 5, 0.3)


def serpent(k, L, t):
    b, a, f, i_ = L["b"], L["a"], L["f"], L["id"]
    cy, keys = 1.5, []
    for j in range(12):
        u = j / 11
        r = 0.36 * (1 - 0.1 * abs(u - 0.2)) * (1 - 0.85 * smooth(0.45, 1, u)) + 0.03
        keys.append([0.5 * math.sin(u * 9.2) * smooth(0, 0.2, u), cy + 0.28 * math.sin(u * 8 + 0.6) * smooth(0, 0.15, u), -2.1 + 5.5 * u, r, r])
    black, white = max(b) < 0.3, min(b) > 0.95
    s = k.tube("Body", keys, skin(b, mix(a, b, 0.3) if white else a, back=mix(b, a, 0.25) if black else shade(b, 0.7)), 72, 18)
    iris = {"AbyssalEmperor": a, "TheForgottenOne": f, "EclipseSerpent": f}.get(i_, rgb("#FFD23F"))
    dragon_head(k, keys[0], -2.05, b, a, f, iris)
    k.scales(s, rgb("#3A3A44") if black else shade(b, 1.1), 0.08, 0.86, 15, (-5, 24, 52), 0.2, 0.035)  # 15 rows: under the 16k cap
    for j in range(17):
        u, big = 0.07 + j * 0.052, j % 2 == 0
        p, nn = s.at(u, 90)
        k.crystal("Glow" if big else "Fin", p, nn + V3(0, 0, 0.55), 0.42 * (1 - 0.6 * u) * (1 if big else 0.65), 0.1 * (1 - 0.5 * u), a if big else f)
    for j in range(13):  # belly bands
        u = 0.08 + j * 0.065
        k.line("Body", s, [(u, -130), (u - 0.004, -90), (u, -50)], 0.035, shade(a, 0.85), 6, 8)
    k.cracks(s, a, 5, 0.022, 0.1, 0.75)
    for u, sz in ((0.24, 0.75), (0.5, 0.5)):
        for sx in (-1, 1):
            p = side_pt(s, u, sx)
            q = p - V3(sx * 0.05, 0, 0)
            k.fin("Fin", [q - BACK * 0.16, q + BACK * 0.16], [p + V3(sx * 0.9, 0.5, 0.35) * sz, p + V3(sx, 0.2, 0.8) * sz, p + V3(sx * sz * 0.5, -0.1, sz * 0.9)], 0.13, b, f, 5, 0.28)
    e = V3(*keys[-1][:3])
    for sy in (-1, 1):
        k.fin("Fin", [e + V3(0, sy * 0.06, -0.15), e], [e + V3(0, sy * 0.6, 0.42), e + V3(0, sy * 0.34, 0.62), e + V3(0, 0, 0.36)], 0.12, f, mix(a, WHITE, 0.2), 4, 0.25)
    x0 = keys[0][0]
    k.crystal("Glow", V3(x0, keys[0][1] + 0.4, -2.3), V3(0, 1, 0.5), 0.5, 0.11, a)
    if i_ in ("AbyssalEmperor", "TheForgottenOne"):
        pair(lambda sx: k.crystal("Glow", V3(x0 + sx * 0.18, keys[0][1] + 0.37, -2.2), V3(sx * 0.35, 1, 0.5), 0.4, 0.085, a))


EEL_IRIS = {"GhostEel": "#7CF3FF", "TreasureEel": "#2ECC71", "GulperEel": "#B05CFF", "MorayEel": "#FFD23F"}


def eel(k, L, t):
    b, a, f, i_ = L["b"], L["a"], L["f"], L["id"]
    cy, gulp = 1.2, i_ == "GulperEel"
    keys = []
    for j in range(10):
        u = j / 9
        r = (0.3 if j else 0.2) * (1 - 0.8 * smooth(0.35, 1, u)) + (0.16 * math.exp(-((u - 0.1) ** 2) / 0.01) if gulp else 0)
        keys.append([0.3 * math.sin(u * 8) * smooth(0.05, 0.3, u), cy + 0.06 * math.sin(u * 7), -2.1 + 4.4 * u, r * 0.85, r])
    body = b if max(b) > 0.2 else rgb("#2A2838")
    s = k.tube("Body", keys, skin(body, a, back=shade(body, 0.6)), 60, 18)
    z, m = -2.1, 1.5 if gulp else 1
    up = cy + 0.12 + 0.06 * m
    k.tube("Body", [[0, up, z - 0.35 * m, 0.13, 0.08], [0, up, z, 0.25, 0.17], [0, cy + 0.1, z + 0.4, 0.22, 0.2]], skin(body, body), 14, 16, side=X)
    k.tube("Body", [[0, cy - 0.15 * m, z - 0.34 * m, 0.11 * m, 0.05], [0, cy - 0.16 * m, z, 0.24 * m, 0.1 * m], [0, cy - 0.1, z + 0.4, 0.24, 0.16]], skin(shade(body, 0.9), a, split=0), 14, 16, side=X)
    k.ball("Body", (0, cy, z + 0.02), (0.36 * m, 0.24 * m, 0.5), V3(0.45, 0.05, 0.12), ao=False)
    for sx in (-1, 1):
        for n in range(5):
            zz, w = z - 0.3 * m + n * 0.085, sx * (0.09 + n * 0.028)
            k.cone("Body", (w, cy + 0.06 * m + 0.02, zz), (w, cy - 0.05, zz - 0.02), 0.022, TOOTH, 4, flat=True, ao=False)
            k.cone("Body", (w, cy - 0.09 * m, zz + 0.03), (w, cy + 0.02, zz + 0.01), 0.02, TOOTH, 4, flat=True, ao=False)
    pair(lambda sx: k.eyeball(V3(sx * 0.2, cy + 0.2 + 0.05 * m, z + 0.04), V3(sx, 0.25, -0.6), 0.1, rgb(EEL_IRIS.get(i_, "#F2B03A")), lid=shade(body, 0.65)))
    edge = mix(f, a, 0.35)
    top = [s.at(u, 90)[0] - UP * 0.04 for u in (0.14, 0.3, 0.45, 0.6, 0.75, 0.9, 0.98)]
    k.fin("Fin", top, [p + V3(0, h, 0.16) for p, h in zip(top, (0.08, 0.24, 0.3, 0.3, 0.26, 0.2, 0.06))], 0.12, body, edge, 18, 0.2)
    bot = [s.at(u, -90)[0] + UP * 0.04 for u in (0.45, 0.6, 0.75, 0.9, 0.98)]
    k.fin("Fin", bot, [p - V3(0, h, -0.14) for p, h in zip(bot, (0.05, 0.18, 0.18, 0.14, 0.05))], 0.1, body, edge, 11, 0.2)

    def pec(sx):
        p = side_pt(s, 0.16, sx)
        k.fin("Fin", [p + UP * 0.08, p - UP * 0.08], [p + V3(sx * 0.24, 0.14, 0.2), p + V3(sx * 0.3, -0.02, 0.26), p + V3(sx * 0.2, -0.16, 0.16)], 0.09, body, mix(f, a, 0.5), 4)

    limb(k, pec)
    if L.get("spots") or i_ == "MorayEel":
        for n in range(16):
            q = (15, 48, -8, 35)[n % 4]
            for sg in (0, 1):
                p, nn = s.at(0.2 + n * 0.045, 180 - q if sg else q)
                k.plate("Body", p, nn, BACK, 0.065, 0.075, 0.018, a if i_ == "MorayEel" else f, 7)
    else:
        k.scales(s, shade(body, 1.2), 0.2, 0.82, 16, (0, 32), 0.12, 0.02)
    if L.get("glow"):
        k.cracks(s, a, 6, 0.016, 0.15, 0.85)
    if gulp or i_ == "GhostEel":
        for n in range(8):
            for sg in (0, 1):
                p, nn = s.at(0.2 + n * 0.09, 180 + 20 if sg else -20)
                k.ball("Glow", p, (0.08, 0.08, 0.05), rgb("#B05CFF" if gulp else "#7CF3FF"), nn, 7, 5, ao=False)


def tentacle(k, pts, r, b, a, suckers=True):
    keys = [[*p, max(r * (1 - 0.9 * n / (len(pts) - 1)), 0.02)] for n, p in enumerate(pts)]
    s = k.tube("Body", keys, lambda u, v, p: mix(mix(a, b, smooth(-0.55, 0.0, v)), shade(b, 0.7), smooth(0.5, 1, v)), 26, 10)
    for n in range(8 if suckers else 0):
        u = 0.12 + n * 0.1
        w = 0.45 * r * (1 - 0.85 * u)
        for q in (-112, -68):
            p, nn = s.at(u, q)
            k.plate("Body", p, nn, V3(0.3, 0, 1), w, w, 0.03, mix(a, WHITE, 0.35), 6)
    return s


OCTO_IRIS = {"KelpKraken": "#FFD23F", "CrystalKraken": "#FF5CF0", "BlueRingedOctopus": "#1F6BFF", "DumboOctopus": "#5B3DFF"}


def octopus(k, L, t):
    b, a, f, i_ = L["b"], L["a"], L["f"], L["id"]
    kraken, dumbo = i_ in ("KelpKraken", "CrystalKraken"), i_ == "DumboOctopus"
    head = [[0, 2.98, 0.42, 0.22, 0.24], [0, 2.7, 0.3, 0.62, 0.66], [0, 2.25, 0.16, 0.74, 0.78], [0, 1.8, 0.0, 0.58, 0.6], [0, 1.45, -0.06, 0.56, 0.56], [0, 1.2, -0.02, 0.5, 0.5]]
    s = k.tube("Body", head, lambda u, v, p: mix(mix(b, shade(b, 1.15, 0.85), smooth(2.0, 2.9, p[1])), shade(b, 0.62), smooth(0.0, 0.9, v) * 0.8), 34, 24, side=X)
    iris = rgb(OCTO_IRIS.get(i_, "#FFC83D"))
    pair(lambda sx: k.eyeball(V3(sx * 0.4, 1.78, -0.42), V3(sx * 0.65, 0.1, -1), 0.23 if dumbo else 0.19, iris, kraken, shade(b, 0.75)))
    if kraken:
        pair(lambda sx: k.tube("Body", [[sx * 0.14, 1.96, -0.62, 0.06], [sx * 0.42, 2.06, -0.58, 0.1], [sx * 0.66, 2.16, -0.3, 0.05]], shade(b, 0.55), 9, 8))
        k.maw((0, 1.4, -0.66), (0, 0, -1), 0.24, 0.11, 0.16, shade(b, 0.7), 8, 0.1, smile=0.06)
    else:
        k.tube("Body", [[-0.16, 1.5, -0.6, 0.012], [0, 1.43, -0.63, 0.03], [0.16, 1.5, -0.6, 0.012]], DARK, 10, 6, ao=False)
    for n in range(8):
        q = math.radians(22.5 + n * 45)
        d, sd = V3(math.cos(q), 0, math.sin(q)), V3(-math.sin(q), 0, math.cos(q)) * 0.16 * (-1) ** n
        curl = 0.25 + 0.22 * ((n * 3) % 4) / 3
        k.tag = f"Arm{n}"
        ts = tentacle(k, [d * 0.3 + UP * 1.22, d * 0.72 + UP * 0.94, d * 1.08 + sd + UP * 0.7, d * 1.42 + sd * 2 + UP * 0.78, d * 1.6 + sd * 3.2 + UP * (0.8 + curl), d * 1.42 + sd * 3.8 + UP * (1.0 + curl)], 0.27, b, a)
        for m in range(3 if kraken else 0):
            p, nn = ts.at(0.3 + m * 0.17, 90)
            k.crystal("Glow", p, nn, 0.2 - 0.04 * m, 0.05, a)
        k.tag = None
        q += math.pi / 8  # web between the arms
        k.ball("Body", V3(math.cos(q) * 0.5, 1.08, math.sin(q) * 0.5), (0.5, 0.2, 0.5), shade(b, 0.8), seg=10, rows=6)
    if dumbo:
        limb(k, lambda sx: k.fin("Fin", [[sx * 0.55, 2.55, 0.15], [sx * 0.62, 2.2, 0.2]], [[sx * 1.05, 2.98, 0.2], [sx * 1.42, 2.6, 0.3], [sx * 1.1, 2.2, 0.3]], 0.2, b, a, 5, 0.06), "Ear")
    if i_ == "BlueRingedOctopus":
        for u in (0.22, 0.42, 0.6):
            for q in (20, 62, 118, 160, 200, 340):
                p, nn = s.at(u, q)
                k.plate("Body", p, nn, UP, 0.15, 0.15, 0.03, f, 10)
                k.plate("Glow", p + nn * 0.012, nn, UP, 0.115, 0.115, 0.032, rgb("#2A8BFF"), 10)
                k.plate("Body", p + nn * 0.03, nn, UP, 0.065, 0.065, 0.032, f, 8)
    elif kraken:
        for n in range(7):
            q, big = math.radians(n * 360 / 7 + 13), n % 2 == 1
            c, d = math.cos(q), math.sin(q)
            k.crystal("Glow" if big else "Fin", V3(c * 0.5, 2.62, 0.28 + d * 0.5), V3(c * 0.55, 1, d * 0.55), 0.62 if big else 0.45, 0.13, a if big else shade(f, 1.5))
        k.cracks(s, a, 7, 0.02, 0.12, 0.8)
    else:
        for n in range(16):
            p, nn = s.at(0.14 + 0.045 * n, 20 + (n * 67) % 140)
            r = 0.12 + 0.04 * (n % 3)
            k.ball("Body", p, (r, r, 0.06), mix(b, WHITE, 0.4) if dumbo else shade(b, 0.78), nn, 9, 5)


def turtle(k, L, t):
    b, a, f, i_ = L["b"], L["a"], L["f"], L["id"]
    king, cy = i_ == "AbyssalTurtleKing", 1.0
    sc = rgb("#6A4A9A") if king else mix(b, a, 0.42)
    dome = lambda x, z: cy + 0.1 + 0.62 * math.sqrt(max(1 - (x / 1.02) ** 2 - ((z - 0.05) / 1.25) ** 2, 0))
    k.ball("Body", (0, cy + 0.1, 0.05), (2.04, 1.24, 2.5), shade(b, 0.55), seg=28, rows=14)
    k.ball("Body", (0, cy - 0.02, 0.05), (1.85, 0.66, 2.3), a, seg=24, rows=10)
    ringp = lambda q, rx, rz: (rx * math.cos(q), cy + 0.06, 0.05 + rz * math.sin(q))
    k.tube("Body", [[*ringp(2 * math.pi * n / 24, 1.06, 1.3), 0.1, 0.08] for n in range(25)], mix(b, f, 0.45), 64, 8)
    for n in range(20):
        k.ball("Body", ringp(2 * math.pi * (n + 0.5) / 20, 1.1, 1.34), (0.26, 0.17, 0.26), mix(b, a, 0.25) if n % 2 else mix(b, f, 0.3), seg=8, rows=5, flat=True)

    def scute(x, z, w, l):
        e, p = 0.03, V3(x, dome(x, z), z)
        n = unit(V3(dome(x - e, z) - dome(x + e, z), 2 * e, dome(x, z - e) - dome(x, z + e)))
        k.plate("Body", p - n * 0.03, n, BACK, w, l, 0.1, np.clip(b * (0.95 + 0.25 * k.r.random()), 0, 1))
        k.plate("Glow" if L.get("glow") else "Body", p + n * 0.04, n, BACK, w * 0.45, l * 0.45, 0.05, a)
        return p, n

    tops = [scute(0, z, 0.27, 0.25) for z in (-0.82, -0.38, 0.06, 0.5, 0.92)]
    for sx in (-1, 1):
        for z in (-0.6, -0.16, 0.28, 0.7):
            scute(sx * 0.47, z, 0.25, 0.24)
        for z in (-0.36, 0.06, 0.48):
            scute(sx * 0.8, z, 0.17, 0.2)
    hs = k.tube("Body", [[0, cy + 0.06, -2.1, 0.07, 0.06], [0, cy + 0.14, -1.98, 0.2, 0.18], [0, cy + 0.2, -1.68, 0.31, 0.3], [0, cy + 0.16, -1.35, 0.25, 0.24], [0, cy + 0.08, -1.05, 0.24, 0.22]], skin(sc, mix(a, WHITE, 0.2)), 24, 18, side=X)
    k.cone("Body", (0, cy + 0.14, -2.0), (0, cy - 0.04, -2.16), 0.12, mix(f, a, 0.4), 7)
    k.eye(hs, 0.32, 20, 0.13, rgb("#5CFFE0" if king else "#FFD23F"), lid=shade(sc, 0.7))
    smile(k, hs, 0.06, 70, 0.016, 0.14)
    for n in range(6):
        p, nn = hs.at(0.55 - (n // 2) * 0.12, 70 if n % 2 else 110)
        k.plate("Body", p, nn, BACK, 0.085, 0.09, 0.025, shade(b, 0.9))
    if king:
        for p, n in tops:
            k.crystal("Glow", p, n + V3(0, 0, 0.35), 0.5, 0.11, a)
        for n in range(5):
            x = (n - 2) * 0.11
            k.crystal("Glow" if n % 2 == 0 else "Fin", V3(x, cy + 0.42 - abs(x) * 0.25, -1.6), V3(x * 2, 1, 0.15), 0.4 - abs(n - 2) * 0.07, 0.065, f)

    def legs(sx):
        r0 = V3(sx * 0.72, cy - 0.02, -0.98)
        k.fin("Fin", [r0, [sx * 0.95, cy - 0.02, -0.56]], [[sx * 1.75, cy - 0.2, -0.5], [sx * 2.05, cy - 0.24, 0.1], [sx * 1.72, cy - 0.2, 0.16]], 0.34, sc, shade(sc, 0.72), 0, 0, 7, 20, sweep=(sx * 0.1, 0.1, -0.22))
        for n in range(7):
            v = 0.2 + 0.1 * n
            p = mix(r0, V3(sx * 1.9, cy - 0.22, -0.15), v) + V3(sx * 0.1, 0.1 + 0.1 * (1 - v), 0.02 - 0.12 * math.sin(v * math.pi) + 0.12 * (n % 2))
            k.plate("Fin", p, UP, V3(1, 0, 0.5), 0.1, 0.1, 0.05, b)

    def hind(sx):
        k.fin("Fin", [[sx * 0.62, cy - 0.02, 0.95], [sx * 0.4, cy - 0.02, 1.12]], [[sx * 1.15, cy - 0.16, 1.35], [sx * 1.0, cy - 0.18, 1.66], [sx * 0.66, cy - 0.15, 1.55]], 0.26, sc, shade(sc, 0.72), 0, 0, nu=13)

    limb(k, legs)
    limb(k, hind, "Back")
    k.cone("Body", (0, cy, 1.2), (0, cy - 0.04, 1.62), 0.12, sc, 8)
    if i_ == "FossilTurtle":
        for q in (30, 75, 120, 200, 260):
            c, d = math.cos(math.radians(q)), math.sin(math.radians(q))
            p = V3(0.9 * c, cy + 0.25, 1.1 * d)
            k.crystal("Fin", p, p - V3(0, cy - 0.5, 0), 0.3, 0.08, WHITE * 0.85)


def jelly(k, L, t):
    b, a, f, i_ = L["b"], L["a"], L["f"], L["id"]
    queen, crown, comb, void = (i_ == n for n in ("AbyssalJellyQueen", "CrownJellyfish", "CombJelly", "VoidJelly"))
    base = rgb("#3A1F66") if void else b
    R, y0, S = 0.86, 2.2, 40
    prof = curve([(0.05, 0.92), (0.35, 0.88), (0.64, 0.74), (0.85, 0.48), (0.97, 0.16), (1.0, -0.08), (0.94, -0.2), (0.82, -0.14), (0.6, 0.1), (0.3, 0.3), (0.05, 0.36)], 26)
    loops = []
    for r, y in prof:
        low, loop = smooth(0.4, -0.2, y) if r > 0.5 else 0, []
        for j in range(S):
            q = 2 * math.pi * j / S
            rr = r * R * (1 + 0.035 * math.cos(q * 8) * smooth(0.2, 0.9, r))
            loop.append(V3(math.cos(q) * rr, y0 + y * 0.95 - 0.1 * low * abs(math.cos(q * 4)), math.sin(q) * rr))
        loops.append(loop)
    top_c = shade(base, 1.1, 0.9)
    k.rings("Body", loops, lambda u, v, p: mix(mix(top_c, base, smooth(0.0, 0.3, u)), a, smooth(0.3, 0.52, u)) if u < 0.6 else mix(a, shade(a, 0.6), smooth(0.6, 0.8, u)))

    def bell(q, h, grow=1.0):
        r = R * math.sqrt(max(1 - h * h, 0)) * grow
        return V3(math.cos(q) * r, y0 + h * 0.88, math.sin(q) * r)

    pair(lambda sx: k.eyeball(bell(math.radians(-90 + sx * 27), 0.12, 0.97), V3(sx * 0.4, 0.05, -1), 0.15, rgb("#5CFFE0") if void else f, void, shade(base, 0.75)))
    k.tube("Body", [[-0.1, y0 - 0.02, -0.86, 0.01], [0, y0 - 0.07, -0.875, 0.024], [0.1, y0 - 0.02, -0.86, 0.01]], DARK, 8, 6, ao=False)
    for n in range(8):
        q = math.radians(n * 45 + 22.5)
        if comb or void or queen:
            k.tube("Glow", [[*bell(q, h, 1.015), 0.026] for h in (0.2, 0.45, 0.7, 0.88, 0.97)], (a, f)[n % 2] if comb else a, 12, 6, ao=False)
        elif math.sin(q) > -0.5:
            p = bell(q, 0.55)
            k.ball("Body", p, (0.24, 0.3, 0.07), mix(a, WHITE, 0.35), p - V3(0, y0 - 0.2, 0), 10, 5)
    for n in range(16):
        q = 2 * math.pi * n / 16
        k.ball("Glow" if L.get("glow") else "Body", V3(math.cos(q) * 0.88, y0 - 0.2, math.sin(q) * 0.88), (0.13, 0.13, 0.13), a if void else f, seg=7, rows=5, ao=False)
    k.tag = "Tent"
    for n in range(12):
        q = 2 * math.pi * (n + 0.3) / 12
        d, sd = V3(math.cos(q), 0, math.sin(q)), V3(-math.sin(q), 0, math.cos(q)) * 0.12
        ln, y = 1.15 + 0.175 * ((n * 5) % 3), y0 - 0.12
        k.tube("Fin", [[*(d * 0.74 + UP * y), 0.05], [*(d * 0.78 + sd + UP * (y - ln * 0.35)), 0.04], [*(d * 0.7 - sd + UP * (y - ln * 0.7)), 0.032], [*(d * 0.74 + sd + UP * (y - ln)), 0.012]], lambda u, v, p: mix(f, a, u), 16, 6)
    k.tag = "Core"
    for n in range(4):  # ruffled arms
        q = math.radians(45 + n * 90)
        d, sd = V3(math.cos(q), 0, math.sin(q)), V3(-math.sin(q), 0, math.cos(q))
        mid = [d * (0.2 + 0.08 * math.sin(j * 0.75)) + UP * (y0 + 0.1 - 1.55 * j / 12) for j in range(13)]
        for sg in (-1, 1):
            edge = [p + sd * sg * 0.2 * (1 - 0.05 * j) * (1 if (j % 2 == 1) == (sg > 0) else 0.45) + d * 0.06 * (-1) ** j for j, p in enumerate(mid)]
            k.fin("Fin", mid, edge, 0.1, a, mix(a, WHITE, 0.4), 0, 0, 2, 25)
    k.tag = None
    if queen or crown:
        m = 7 if queen else 9
        for n in range(m):
            q = 2 * math.pi * n / m + 0.2
            k.crystal("Glow" if queen else "Fin", bell(q, 0.86) - UP * 0.04, V3(math.cos(q) * 0.5, 1, math.sin(q) * 0.5), 0.5 if n % 2 == 0 else 0.34, 0.1, f)


SQUID_IRIS = {"KrakenSquid": "#FFD23F", "PrimordialSquid": "#FFFF6A", "VampireSquid": "#3FA9FF"}


def squid(k, L, t):
    b, a, f, i_ = L["b"], L["a"], L["f"], L["id"]
    cy, vamp, glow = 1.3, i_ == "VampireSquid", bool(L.get("glow"))
    body = [(-1.95, 0.04, 0.04), (-1.55, 0.26, 0.25), (-0.9, 0.46, 0.44), (-0.2, 0.54, 0.5), (0.3, 0.5, 0.47), (0.5, 0.36, 0.34), (0.85, 0.42, 0.38), (1.15, 0.28, 0.26)]
    s = k.tube("Body", [[0, cy, *r] for r in body], skin(b, mix(b, a, 0.7), back=shade(b, 0.65)), 46, 22, side=X)
    k.tube("Body", [[0.52 * math.cos(q), cy + 0.485 * math.sin(q), 0.36, 0.05] for q in (2 * math.pi * n / 16 for n in range(17))], shade(b, 0.7), 34, 7)
    pair(lambda sx: k.eyeball(V3(sx * 0.4, cy + 0.06, 0.82), V3(sx, 0.2, -0.15), 0.21, rgb(SQUID_IRIS.get(i_, "#FFC83D")), glow, shade(b, 0.6)))
    ft = shade(f, 1.5) if max(f) < 0.45 else f
    if vamp:
        limb(k, lambda sx: k.fin("Fin", [[sx * 0.4, cy + 0.2, -0.95], [sx * 0.46, cy + 0.15, -0.5]], [[sx * 0.95, cy + 0.5, -0.95], [sx * 1.12, cy + 0.42, -0.6], [sx * 0.85, cy + 0.3, -0.32]], 0.16, b, a, 4, 0.06))
    else:
        limb(k, lambda sx: k.fin("Fin", [[0, cy, -1.9], [sx * 0.24, cy, -1.4], [sx * 0.42, cy, -0.8]], [[sx * 0.3, cy + 0.03, -1.82], [sx * 1.0, cy + 0.12, -1.15], [sx * 0.55, cy + 0.04, -0.62]], 0.2, b, mix(ft, a, 0.3), 8, 0.06, sweep=(0, 0.06, 0)))
    for n in range(8):
        q = math.radians(n * 45 + 22.5)
        d, sd = V3(math.cos(q), math.sin(q), 0), V3(-math.sin(q), math.cos(q), 0) * 0.1 * (-1) ** n
        ln = 1.55 + 0.125 * (n % 3)
        o = lambda e, z: V3(0, cy, z) + e
        tentacle(k, [o(d * 0.2, 1.05), o(d * 0.4 + sd, 1.05 + ln * 0.35), o(d * 0.44 - sd, 1.05 + ln * 0.7), o(d * 0.62 + sd, 1.05 + ln)], 0.14, b, a, False)
        if vamp:  # cloak between the arms
            e = V3(math.cos(q + math.pi / 4), math.sin(q + math.pi / 4), 0)
            row = lambda g: [o(g * r, z) for r, z in ((0.22, 1.08), (0.4, 1.5), (0.46, 2.1))]
            k.fin("Fin", row(d), row(e), 0.06, b, b, 0, 0, 4, 9)
    if not vamp:
        for sx in (-1, 1):
            pts = [(0.16, -0.1, 1.05, 0.08), (0.5, -0.22, 1.9, 0.06), (0.4, -0.1, 2.8, 0.055), (0.6, 0.05, 3.4, 0.06)]
            k.tube("Body", [[sx * x, cy + y, z, r] for x, y, z, r in pts], b, 18, 8)
            k.ball("Body", (sx * 0.6, cy + 0.05, 3.52), (0.26, 0.14, 0.55), a, seg=10, rows=7)
    for n in range(14):
        q, r, lit = (60, 25, 78, 42)[n % 4], 0.1 + 0.04 * (n % 3), vamp and n % 3 == 0
        for sg in (0, 1):
            p, nn = s.at(0.14 + n * 0.035, 180 - q if sg else q)
            k.ball("Glow" if lit else "Body", p, (r, r, 0.05), a if lit else shade(b, 0.7), nn, 8, 5)
    if glow:
        k.cracks(s, a, 7, 0.022, 0.15, 0.6)
    if glow or i_ == "ColossalSquid":
        for n in range(5):
            p, nn = s.at(0.2 + n * 0.09, 90)
            k.crystal("Glow" if glow else "Fin", p, nn + V3(0, 0, 0.4), 0.3 - 0.02 * n, 0.08, a)


def whale(k, L, t):
    b, a, f, i_ = L["b"], L["a"], L["f"], L["id"]
    sperm, blue = i_ == "SpermWhale", i_ == "BlueWhale"
    cy = 1.3
    P = [0.62, 0.92, 1.0, 0.98, 0.85, 0.6, 0.34, 0.16] if sperm else [0.3, 0.74, 0.96, 1.0, 0.86, 0.6, 0.32, 0.15]
    W, H = (0.72, 0.78) if sperm else ((0.8, 0.68) if blue else (0.86, 0.78))
    keys = [[0, cy + 0.12 * smooth(0.5, 1, n / 7), -2.2 + 5 * n / 7, W * P[n], H * P[n]] for n in range(8)]
    keys[0][2] += 0.08
    keys.insert(0, [0, cy, -2.24, W * P[0] * 0.45, H * P[0] * 0.45])  # rounded nose
    s = k.tube("Body", keys, skin(b, mix(b, a, 0.6) if sperm else a, split=-0.3), 48, 28, side=X, square=0.88 if sperm else 0.95)
    k.eye(s, 0.24, -2, 0.19, rgb({"PhantomGalleonWhale": "#7CF3FF", "AncientWhale": "#9FE8FF"}.get(i_, "#3A6EA5")), glow=L.get("glow"), lid=shade(b, 0.65))
    if sperm:
        k.tube("Body", [[0, cy - 0.62, -1.95, 0.1, 0.06], [0, cy - 0.66, -1.5, 0.17, 0.1], [0, cy - 0.62, -0.7, 0.24, 0.16]], mix(b, a, 0.7), 14, 12, side=X)
        for n in range(7):
            z = -1.85 + n * 0.14
            pair(lambda sx: k.cone("Body", (sx * 0.12, cy - 0.6, z), (sx * 0.13, cy - 0.47, z), 0.035, WHITE, 5, ao=False))
            for sg in (0, 1):
                k.line("Body", s, mirror([(0.3 + n * 0.075, q) for q in (-25, 5, 34)], sg), 0.022, shade(b, 0.7), rings=8)
    else:
        for sg in (0, 1):
            k.line("Body", s, mirror([(0.012, 0), (0.08, -8), (0.16, -18), (0.22, -22), (0.25, -16)], sg), 0.03, shade(b, 0.35), 6, 16)
        for q in range(-140, -39, 12):  # throat grooves
            k.line("Body", s, [(0.06, q), (0.2, q), (0.38, q), (0.5, q)], 0.028, shade(a, 0.75), 5, 12)
    p, n = s.at(0.24, 90)
    k.ball("Body", p, (0.26, 0.4, 0.12), shade(b, 0.6), n, 12, 5)
    pair(lambda sx: k.ball("Body", p + n * 0.05 + V3(sx * 0.05, 0, 0), (0.05, 0.15, 0.05), DARK, n, 8, 5, ao=False))
    ft = shade(f, 1.3)

    def flip(sx):
        o = side_pt(s, 0.36, sx, -30) - V3(sx * 0.08, 0, 0)
        ln = sx * (1.0 if sperm or blue else 1.25)
        k.fin("Fin", [o - BACK * 0.2, o + BACK * 0.24], [o + V3(0.75 * ln, -0.3, 0.5), o + V3(0.85 * ln, -0.34, 0.72), o + V3(0.6 * ln, -0.28, 0.82)], 0.28, b, ft, 0, 0, nu=15)

    limb(k, flip)
    y, tz = cy + 0.12, 2.75
    pair(lambda sx: k.fin("Fin", [[0, y, tz - 0.3], [0, y, tz + 0.12]], [[sx * 1.15, y + 0.12, tz + 0.5], [sx * 1.3, y + 0.14, tz + 0.72], [sx * 0.16, y + 0.02, tz + 0.5]], 0.26, b, ft, 0, 0, 7, 21))
    d = s.at(0.7, 90)[0] - UP * 0.08
    k.fin("Fin", [d - BACK * 0.22, d + BACK * 0.22], [d + V3(0, 0.3, 0.26), d + V3(0, 0.26, 0.4)], 0.18, b, ft, 0, 0, nu=11)
    if i_ == "PhantomGalleonWhale":  # masts and ghost sails
        for z, h in ((-0.6, 1.25), (0.35, 1.5), (1.15, 1.0)):
            m = V3(0, cy + (0.6 if z < 1 else 0.35), z)
            k.tube("Fin", [[*m, 0.06], [*(m + UP * h), 0.04]], rgb("#4A7A8A"), 4, 8)
            k.fin("Glow", [m + V3(-0.5, h * 0.92, 0), m + V3(0.5, h * 0.92, 0)], [m + V3(-0.6, h * 0.3, 0), m + V3(0.6, h * 0.3, 0)], 0.07, rgb("#E8FFFF"), rgb("#9FE8FF"), 4, 0.1, sweep=(0, 0, -0.22))
        k.cracks(s, rgb("#9FE8FF"), 7, 0.022)
    elif i_ == "AncientWhale":
        k.cracks(s, a, 10, 0.026)
        for j in range(8):
            p, n = s.at(0.34 + j * 0.05, 90 + (14 if j % 2 else -14))
            k.crystal("Glow" if j % 2 else "Fin", p, n + V3(0, 0, 0.3), 0.5 - 0.03 * j, 0.12, a if j % 2 else shade(b, 1.5))
    elif blue:
        for j in range(18):
            q = (25, 55, 40, 72)[j % 4]
            for sg in (0, 1):
                p, n = s.at(0.3 + j * 0.03, 180 - q if sg else q)
                k.plate("Body", p, n, BACK, 0.06, 0.07, 0.014, mix(b, a, 0.55), 8)


def angler(k, L, t):
    b, a, f, i_ = L["b"], L["a"], L["f"], L["id"]
    king, fang = i_ == "MidnightSovereign", i_ == "Fangtooth"
    body = b if max(b) > 0.28 else mix(b, rgb("#5A3A4A"), 0.35)
    cy = 1.3
    tall = 1.22 if fang else 1.0  # Fangtooth: a deep, flat-sided body, not a ball
    s = k.tube("Body", [[0, cy, -0.95, 0.5, 0.5 * tall], [0, cy + 0.02, -0.6, 0.74 / tall, 0.76 * tall], [0, cy + 0.02, -0.1, 0.8 / tall, 0.82 * tall], [0, cy + 0.02, 0.4, 0.58 / tall, 0.6 * tall], [0, cy, 0.85, 0.24, 0.28 * tall], [0, cy, 1.1, 0.1, 0.15]], skin(body, mix(body, a, 0.45), back=shade(body, 0.6)), 36, 26, side=X)
    if fang:
        pair(lambda sx: k.cone("Body", (sx * 0.24, cy - 0.5, -1.0), (sx * 0.27, cy + 0.12, -1.16), 0.085, TOOTH, 6, bend=V3(0, 0, -0.05), rings=6, ao=False))
    k.maw((0, cy - 0.2, -1.02), (0, 0.12, -1), 0.52, 0.34, 0.34, shade(body, 0.75), 7 if fang else 9, 0.34 if fang else 0.26, fangs=True, smile=0.1)
    k.tube("Body", [[-0.5, cy - 0.42, -0.95, 0.1], [0, cy - 0.64, -1.08, 0.17], [0.5, cy - 0.42, -0.95, 0.1]], shade(body, 0.85), 14, 10)
    iris = a if king else rgb("#FF6A4A" if fang else "#7CF3FF")
    pair(lambda sx: k.eyeball(V3(sx * 0.42, cy + 0.4, -0.84), V3(sx * 0.6, 0.3, -1), 0.13 if fang else 0.17, iris, king, shade(body, 0.6)))
    pair(lambda sx: k.tube("Body", [[sx * 0.18, cy + 0.5, -0.98, 0.05], [sx * 0.42, cy + 0.62, -0.88, 0.09], [sx * 0.66, cy + 0.6, -0.62, 0.05]], shade(body, 0.55), 9, 8))
    if not fang:  # lure
        lure = a if king else rgb("#FFF27A")
        k.tube("Body", [[0, cy + 0.72, -0.5, 0.07], [0, cy + 1.25, -0.6, 0.05], [0, cy + 1.48, -1.0, 0.04], [0, cy + 1.22, -1.32, 0.035]], shade(body, 0.8), 18, 8)
        k.ball("Glow", (0, cy + 1.1, -1.36), (0.32, 0.32, 0.32), lure, seg=14, rows=9, ao=False)
        for n in range(3):
            c, d = math.cos(n * 2.1), math.sin(n * 2.1)
            k.cone("Glow", (0.05 * c, cy + 0.98, -1.36 + 0.05 * d), (0.14 * c, cy + 0.74, -1.36 + 0.14 * d), 0.03, lure, 5, ao=False)
    tp = shade(f if king else mix(f, body, 0.45), 1.35)
    if fang:  # one smooth sail instead of spines
        root = [s.at(0.3 + n * 0.08, 90)[0] - UP * 0.04 for n in range(6)]
        k.fin("Fin", root, [q + V3(0, 0.38 * math.sin(math.pi * (n + 0.6) / 6.2), 0.2) for n, q in enumerate(root)], 0.16, body, tp, 4, 0.12)
    for n in range(0 if fang else 7):
        p, nn = s.at(0.3 + n * 0.085, 90)
        k.cone("Fin", p - nn * 0.04, p + nn * 0.3 + V3(0, 0, 0.14), 0.065, tp, 6)
    for n in range(0 if fang else 14):  # warts
        q, r = (18, 50, -14, 34)[n % 4], 0.05 + 0.025 * (n % 3)
        for sg in (0, 1):
            p, nn = s.at(0.3 + n * 0.042, 180 - q if sg else q)
            k.cone("Body", p - nn * 0.02, p + nn * r, r, shade(body, 1.25), 6, flat=True)

    def pec(sx):
        p = side_pt(s, 0.55, sx) - V3(sx * 0.04, 0, 0)
        k.fin("Fin", [p + UP * 0.15, p - UP * 0.15], [p + V3(sx * 0.32, 0.26, 0.28), p + V3(sx * 0.42, 0, 0.36), p + V3(sx * 0.3, -0.28, 0.24)], 0.15, body, tp, 5, 0.22)

    limb(k, pec)
    k.fin("Fin", [[0, cy - 0.12, 1.02], [0, cy + 0.12, 1.02]], [[0, cy - 0.5, 1.42], [0, cy, 1.6], [0, cy + 0.5, 1.42]], 0.17, body, tp, 6, 0.22)
    if king:
        k.cracks(s, a, 9, 0.022, 0.2, 0.8)
        for n in range(5):
            x, gold = (n - 2) * 0.17, n % 2 == 0
            k.crystal("Glow" if gold else "Fin", V3(x, cy + 0.72 - abs(x) * 0.3, -0.35), V3(x * 1.6, 1, 0.1), 0.62 - abs(n - 2) * 0.1, 0.1, f if gold else a)
