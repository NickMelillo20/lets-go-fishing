"""Zone 12 creatures: Boneyard Abyss (roster.md). Skeletons, ghosts, reapers.

  blender -b --python tools/blender/creatures_zone12.py -- --no-export --preview <folder>
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from animals_reef import limb, pair  # noqa: E402
from creature_kit import X, creature, run  # noqa: E402
from mesh_kit import UP, V3, rgb, shade  # noqa: E402

CY = 1.4  # skeleton spine height (creature_kit.skeleton)
BONE = rgb("#E8E8D0")


def bone_pig(k, c, x):
    """Pink snout, flop ears and nostrils on a skeleton piglet."""
    pink, dark = c.f, shade(c.f, 0.45)
    k.ball("Fin", V3(0, CY + 0.42, -2.12), (0.62, 0.5, 0.36), pink, seg=14, rows=8)
    pair(lambda sx: k.ball("Body", V3(sx * 0.13, CY + 0.42, -2.3), (0.12, 0.17, 0.08), dark, ao=False))
    k.tag = "Ear"
    pair(lambda sx: k.cone("Fin", V3(sx * 0.3, CY + 0.92, -1.2), V3(sx * 0.62, CY + 1.2, -1.0), 0.24, pink, 6, bend=V3(sx * 0.1, 0.02, 0.1)))
    k.tag = None


def rib_eel(k, c, x):
    """Spine and ribs run on well past the default tail."""
    z0, z1 = 1.45, 4.0
    k.tube("Body", [[0, CY, z0, 0.14], [0, CY + 0.05, (z0 + z1) / 2, 0.11], [0, CY + 0.1, z1, 0.05]], c.b, 40, 10, ridge=lambda u: 0.75 + 0.35 * abs(math.cos(u * math.pi * 9)))
    for i in range(7):
        z, ln = z0 + 0.25 + i * 0.32, 0.9 - 0.1 * i
        pair(lambda sx: k.tube("Body", [[0, CY, z, 0.07], [sx * 0.38 * ln, CY - 0.05, z + 0.04, 0.07], [sx * 0.42 * ln, CY - 0.4 * ln, z + 0.08, 0.06], [sx * 0.15 * ln, CY - 0.62 * ln, z + 0.12, 0.04]], c.b, 12, 8))
    e = V3(0, CY + 0.1, z1)
    for sy in (-1, 1):
        k.fin("Fin", [e + V3(0, sy * 0.05, -0.1), e], [e + V3(0, sy * 0.55, 0.4), e + V3(0, sy * 0.3, 0.3), e + V3(0, sy * 0.04, 0.2)], 0.1, c.b, c.a, 4, 0.2)


def shark_jaw(k, c, x):
    """Pointed snout and two rows of fangs."""
    k.cone("Body", V3(0, CY + 0.02, -1.55), V3(0, CY - 0.02, -2.5), 0.34, c.b, 8)
    for i in range(6):
        z = -1.9 + i * 0.22
        w = 0.26 + 0.12 * min(i, 3) * 0.5
        pair(lambda sx: k.cone("Body", V3(sx * w, CY - 0.1, z), V3(sx * w * 0.9, CY - 0.5, z), 0.07, BONE, 5))
        pair(lambda sx: k.cone("Body", V3(sx * w, CY - 0.15, z), V3(sx * w * 0.9, CY + 0.2, z), 0.06, BONE, 5))


def captain(k, c, x):
    """Tricorn hat, eye patch and a cutlass through the ribs."""
    hat, gold = shade(c.f, 1.0), c.a
    hy, hz = CY + 0.66, -1.1
    k.ball("Fin", V3(0, hy, hz), (1.7, 0.18, 1.7), hat, seg=18, rows=6)
    k.ball("Fin", V3(0, hy + 0.2, hz), (1.0, 0.45, 1.0), hat, seg=14, rows=7)
    k.ball("Glow", V3(0, hy + 0.12, hz - 0.5), (0.28, 0.2, 0.1), gold, seg=8, rows=5, ao=False)
    p, n = x.head.at(0.4, 30)
    k.ball("Body", p + n * 0.02, (0.46, 0.46, 0.14), V3(0.04, 0.03, 0.05), n, 12, 6, ao=False)
    k.tube("Fin", [[-0.9, 0.85, 0.2, 0.05], [0.1, 1.5, 0.45, 0.06], [1.0, 2.0, 0.7, 0.04]], rgb("#CFD8DC"), 12, 8)
    k.ball("Glow", V3(-0.95, 0.8, 0.18), (0.22, 0.22, 0.22), gold, seg=8, rows=5, ao=False)


def dragon_bones(k, c, x):
    """Bat wings (bone struts) and a long bony tail ending in green fire."""
    z0 = 1.7
    k.tube("Body", [[0, CY + 0.25, z0, 0.14], [0, CY + 0.2, z0 + 0.9, 0.1], [0, CY + 0.1, z0 + 1.8, 0.04]], c.b, 30, 10, ridge=lambda u: 0.75 + 0.35 * abs(math.cos(u * math.pi * 8)))
    k.crystal("Glow", V3(0, CY + 0.1, z0 + 1.7), V3(0, 0.1, 1), 0.7, 0.14, c.a)

    def wing(sx):
        s = V3(sx * 0.3, CY + 0.7, -0.35)
        k.fin("Fin", [s, s + V3(0, 0, 0.7)], [s + V3(sx * 2.0, 1.0, 0.1), s + V3(sx * 2.5, 0.4, 0.8), s + V3(sx * 1.4, -0.3, 1.3)], 0.08, c.b, shade(c.b, 0.7), 4, 0.25)
        k.tube("Body", [[*s, 0.1], [*(s + V3(sx * 1.2, 0.55, 0.05)), 0.08], [*(s + V3(sx * 2.0, 1.0, 0.1)), 0.05]], c.b, 8, 8)

    limb(k, wing, "Wing")


def kraken_plates(k, c, x):
    """Bone plates and green lights across the head, plus a ring of bone on each arm root."""
    for i in range(9):
        u, ang = 0.18 + 0.07 * i, (20, 80, 140, 200, 260, 320, 50, 170, 290)[i]
        p, n = x.body.at(u, ang)
        k.plate("Body", p, n, UP, 0.3, 0.26, 0.09, BONE, 5)
    for n in range(8):
        q = math.radians(22.5 + n * 45)
        k.ball("Body", V3(math.cos(q) * 0.42, 1.16, math.sin(q) * 0.42), (0.34, 0.18, 0.34), BONE, seg=8, rows=5)


def reaper(k, c, x):
    """Dark hood with glowing eyes, ragged cloak and a glowing scythe."""
    cloth = shade(c.b, 1.35)
    hc = V3(0, 3.08, -0.04)
    k.ball("Body", hc + V3(0, 0.1, 0.1), (1.8, 1.8, 1.8), cloth, seg=18, rows=9)
    k.cone("Body", hc + V3(0, 0.7, 0.45), hc + V3(0, 0.8, 1.15), 0.45, cloth, 8)
    k.ball("Body", hc + V3(0, 0.02, -0.7), (0.95, 0.85, 0.3), V3(0.02, 0.02, 0.03), seg=14, rows=7, ao=False)
    pair(lambda sx: k.ball("Glow", hc + V3(sx * 0.22, 0.05, -0.82),(0.24, 0.17, 0.1), c.a, seg=8, rows=5, ao=False))
    k.tube("Body", [[0, 2.5, 0.04, 0.6, 0.5], [0, 1.8, 0.05, 0.78, 0.62], [0, 1.0, 0.08, 0.72, 0.58]], cloth, 20, 18, side=X)
    for i in range(10):
        q = math.radians(i * 36)
        p = V3(math.cos(q) * 0.7, 1.0, math.sin(q) * 0.56 + 0.08)
        k.cone("Body", p, p + V3(math.cos(q) * 0.08, -0.5 - 0.15 * (i % 3), math.sin(q) * 0.06), 0.16, cloth, 5)
    k.tube("Fin", [[1.0, 0.7, -0.2, 0.06], [1.0, 4.3, -0.2, 0.055]], BONE, 12, 8)
    k.fin("Glow", [V3(1.0, 4.35, -0.2), V3(1.0, 4.05, -0.1)], [V3(1.0, 4.95, -0.8), V3(1.0, 4.9, -1.5), V3(1.0, 4.35, -2.0)], 0.14, c.a, c.a, 3, 0.05)


BATCH = [
    creature("Skelefish", "skeleton", body="#F5F5DC", fin="#9E9E80", accent="#76FF03", features=["fins"]),
    creature("BonePiggy", "skeleton", body="#F5F5DC", fin="#FFB3C6", accent="#76FF03", size=3.3, kind="beast", horns=False,
             features=["tailfin"], extra=bone_pig),
    creature("RibEel", "skeleton", body="#E0E0C8", fin="#757560", accent="#69F0AE", size=5.6, features=["frills"], extra=rib_eel),
    creature("SkeletonShark", "skeleton", body="#EEEED8", fin="#6D6D50", accent="#00E676", size=4.8, features=["fins", "tailfin"], extra=shark_jaw),
    creature("SkeletonCaptain", "skeleton", body="#F5F5DC", fin="#3E2723", accent="#FFD54F", size=4.0, features=["pecs", "tailfin"], extra=captain),
    creature("BoneDragon", "skeleton", body="#E8E8D0", fin="#424242", accent="#00E676", size=6.0, kind="beast", horns=True,
             features=["crest"], extra=dragon_bones),
    creature("NecroKraken", "tentacled", body="#5D5D4A", belly="#8A8A72", fin="#1B1B10", accent="#76FF03", iris="#76FF03", maw=True,
             size=4.2, features=["glowdots", "horn"], extra=kraken_plates),
    creature("ReaperOfTheDeep", "humanoid", body="#2B2B33", belly="#3A3A44", fin="#3A5A3A", accent="#76FF03", iris="#76FF03",
             size=4.6, lower="tail", extra=reaper),
]

if __name__ == "__main__":
    run("zone12", BATCH)
