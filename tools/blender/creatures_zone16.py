"""Zone 16 creatures: The Dreaming Void (roster.md)."""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from animals_reef import limb  # noqa: E402
from creature_kit import V3, creature, run  # noqa: E402

LIME = "#76FF03"


def many_eyes(k, c, x):
    # blinking eyes all over the body
    for u, ang, r in [(0.30, 62, 0.2), (0.45, 118, 0.17), (0.55, 40, 0.15), (0.62, 140, 0.2), (0.74, 75, 0.14), (0.40, -50, 0.13), (0.7, -45, 0.12)]:
        p, n = x.body.at(u, ang)
        k.eyeball(p, n, r * x.r * 1.2, c.a, True, c.b)


def third_eye(k, c, x):
    p, n = x.head.at(0.45, 90)
    k.eyeball(p, n, x.r * 0.2, c.f, True, c.b)


def faceless(k, c, x):
    # hide the eyes under skin
    for u in (0.2, 0.3, 0.4):
        for ang in (20, 160, 0, 180):
            p, n = x.head.at(u, ang)
            k.ball("Body", p, (x.r * 1.1, x.r * 1.1, x.r * 0.6), c.b, n, 14, 7)


def brain(k, c, x):
    p, n = x.crown
    top = p + V3(0, -0.12, 0)
    for sx in (-1, 1):
        k.ball("Glow", top + V3(sx * 0.2, 0.15, 0.05), (0.42, 0.5, 0.55), c.a, None, 12, 7, ao=False)
    k.ball("Body", top + V3(0, 0.12, 0.05), (0.08, 0.5, 0.58), c.b, None, 6, 5)


def cloak(k, c, x):
    root = [V3(-0.55, 2.55, 0.32), V3(0, 2.7, 0.4), V3(0.55, 2.55, 0.32)]
    tip = [V3(-1.0, 0.5, 0.9), V3(0, 0.35, 1.1), V3(1.0, 0.5, 0.9)]
    k.fin("Fin", root, tip, 0.12, c.f, c.a, 5, 0.15)


def one_eye(k, c, x):
    cloak(k, c, x)
    p = x.head.at(0.2, 0)[0]
    k.eyeball(V3(0, p[1] + 0.05, p[2] - 0.0), V3(0, 0, -1), 0.5, c.a, True, c.f)


def runes(k, c, x):
    for i in range(8):
        q = math.radians(180 / 8 + i * 45)
        d = V3(math.cos(q), 0, math.sin(q))
        for j, h in enumerate((0.92, 0.82, 0.74)):
            k.ball("Glow", d * (0.78 + 0.22 * j) + V3(0, h + 0.17, 0), (0.16, 0.1, 0.16), c.a, None, 8, 5, ao=False)


def dreamer(k, c, x):
    def wing(sx):
        root = [V3(sx * 0.55, 2.3, 0.45), V3(sx * 0.6, 2.9, 0.5)]
        tip = [V3(sx * 2.4, 3.1, 0.9), V3(sx * 2.6, 3.7, 1.2), V3(sx * 1.9, 4.2, 1.4)]
        k.fin("Fin", root, tip, 0.14, c.b, c.f, 4, 0.2)

    limb(k, wing, "Wing")
    runes(k, c, x)


BATCH = [
    creature("Eyefish", "fish", body="#311B92", belly="#FFFFFF", fin="#5E35B1", accent=LIME, iris=LIME, wide=1.15,
             features=["fins", "tailfin", "gills"], extra=many_eyes),
    creature("VoidPiglet", "quadruped", body="#4A148C", belly="#76FF03", fin="#1A0033", accent=LIME, iris=LIME,
             features=["tailfin", "gills"], snout="pig", ears="flop", extra=third_eye),
    creature("FacelessEel", "serpent", body="#1A1A1A", belly="#9E9E9E", fin="#4A148C", accent="#9E9E9E", iris="#1A1A1A",
             head="snake", features=["dorsal"], extra=faceless),
    creature("BrainJelly", "tentacled", body="#F48FB1", belly="#FFB3CF", fin="#880E4F", accent=LIME, iris="#880E4F", arms=6,
             tall=1.1, features=["frills", "glowdots"], extra=brain),
    creature("VoidWatcher", "humanoid", body="#212121", belly="#3B3B3B", fin="#6A1B9A", accent=LIME, iris=LIME, lower="legs",
             bulky=1.1, features=["pecs", "frills"], extra=one_eye),
    creature("ElderKraken", "tentacled", body="#4A148C", belly="#7B3FC4", fin="#1A0033", accent=LIME, iris=LIME, arms=8,
             maw=True, tall=1.15, features=["crest", "horn"], extra=runes, size=4.4),
    creature("Leviathan", "serpent", body="#0D47A1", belly="#42A5F5", fin="#000000", accent=LIME, iris=LIME, head="dragon",
             thick=1.3, features=["fins", "scales", "crest", "glowdots"], size=7),
    creature("TheDreamer", "tentacled", body="#1B5E20", belly="#43A047", fin="#000000", accent=LIME, iris=LIME, arms=8,
             maw=True, tall=1.35, features=["crest", "horn"], extra=dreamer, size=5.5),
]

if __name__ == "__main__":
    run("zone16", BATCH)
