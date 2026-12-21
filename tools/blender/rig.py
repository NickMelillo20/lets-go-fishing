"""Bones and vertex weights for the animals, plus the swim motion used for previews.
Positions are studs in Roblox axes. The game's copy of the motion is src/shared/Visual/Swim.luau: keep both the same.

Bones: Base; Spine1..n (down the body); <Limb>L1/L2 and R1/R2 (fins, wings, flippers, legs, hands); Arm<k>1/2 (octopus);
Rim<k>, Tent<k>, Tip<k>, Core1/2 (jellyfish)."""
import math

import numpy as np

# plan: (axis the spine runs along, where bending starts 0..1, joints)
SPINE = dict(fish=("z", 0.35, 4), tang=("z", 0.5, 3), puffer=("z", 0.68, 2), lionfish=("z", 0.4, 4), shark=("z", 0.35, 5), ray=("z", 0.6, 4), serpent=("z", 0.14, 8), eel=("z", 0.16, 7), squid=("z", 0.5, 5), whale=("z", 0.4, 5), angler=("z", 0.6, 3), seahorse=("y", 0.45, 4),
             quadruped=("z", 0.6, 3), bird=("z", 0.6, 2), dragon=("z", 0.42, 6), skeleton=("z", 0.3, 4), humanoid=("y", 0.5, 4))
# plan: (degrees per joint, delay between joints, bend axis y = side to side, x = up and down)
WAVE = dict(fish=(10, 0.7, "y"), tang=(11, 0.7, "y"), puffer=(13, 0.7, "y"), lionfish=(8, 0.7, "y"), shark=(7, 0.6, "y"), ray=(5, 0.7, "y"), serpent=(11, 0.85, "y"), eel=(11, 0.85, "y"), squid=(6, 0.7, "x"), whale=(5, 0.5, "x"), angler=(10, 0.7, "y"), seahorse=(5, 0.8, "x"),
            quadruped=(7, 0.7, "y"), bird=(7, 0.7, "x"), dragon=(9, 0.75, "y"), skeleton=(10, 0.7, "y"), humanoid=(9, 0.8, "x"))
# limb name: (degrees at the body, degrees at the middle, delay); <plan>Fin overrides Fin
FLAP = dict(Fin=(14, 10, 0.9), rayFin=(16, 20, 0.9), whaleFin=(9, 7, 0.9), sharkFin=(5, 4, 0.9), turtleFin=(20, 18, 0.9), squidFin=(14, 12, 0.9), Back=(10, 6, 0.9), Ear=(16, 10, 0.9),
            Leg=(22, 14, 0.9), Hind=(22, 14, 0.9), Wing=(26, 18, 0.9), birdWing=(34, 22, 0.9), Hand=(16, 14, 0.9))
# limbs that swing forward and back (x axis) instead of flapping (z axis), and their phase offset: a trot
SWING = dict(Leg=0.0, Hind=math.pi)
HANGS = ("Leg", "Hind")  # measured from the top down, not out from the middle
SECTORS = 6


def ease(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


class Rig:
    def __init__(self, plan, pieces):
        """pieces: (part, tag, verts). Fills bones {name: (parent, pos)} and weights, one matrix per piece."""
        self.plan, self.bones, self.sub = plan, {"Base": (None, None)}, []
        loose = np.vstack([v for _, t, v in pieces if not t])
        every = np.vstack([v for *_, v in pieces])
        self.bones["Base"] = (None, (every.min(0) + every.max(0)) / 2)
        if plan == "jelly":
            self._jelly(pieces, loose)
        else:
            self._spine(plan, loose)
            self._limbs(pieces)
        names = list(self.bones)
        self.weights = []
        for part, tag, v in pieces:
            # an eye moves as one solid piece
            w = self.weigh(tag, np.tile(v.mean(0), (len(v), 1)) if part == "Eye" else v)
            m = np.column_stack([np.broadcast_to(w.get(n, 0.0), (len(v),)) for n in names])
            self.weights.append(m / m.sum(1, keepdims=True))

    def _spine(self, plan, loose):
        self.joints = []
        if plan not in SPINE:
            return
        axis, start, n = SPINE[plan]
        lo, hi = loose.min(0), loose.max(0)
        self.s = (lambda v: (v[:, 2] - lo[2]) / (hi[2] - lo[2])) if axis == "z" else (lambda v: (hi[1] - v[:, 1]) / (hi[1] - lo[1]))
        sv, parent = self.s(loose), "Base"
        for j in range(n):
            at = start + (0.94 - start) * j / n
            near = loose[np.abs(sv - at) < 0.04]
            pos = near.mean(0) if len(near) else loose.mean(0)
            name = f"Spine{j + 1}"
            self.bones[name] = (parent, pos)
            self.joints.append((name, at))
            parent = name

    def _along(self, v):
        """Spine weights of each vertex."""
        w = {"Base": np.ones(len(v))}
        if not self.joints:
            return w
        s, prev = self.s(v), "Base"
        half = (self.joints[1][1] - self.joints[0][1]) / 2
        for name, at in self.joints:
            t = ease(at - half, at + half, s)
            w[name] = w[prev] * t
            w[prev] = w[prev] * (1 - t)
            prev = name
        return w

    def _reach(self, tag, v):
        if tag[:-1] in HANGS:
            return -v[:, 1]
        return np.hypot(v[:, 0], v[:, 2]) if tag.startswith("Arm") else np.abs(v[:, 0])

    def _limbs(self, pieces):
        self.limbs = {}
        for tag in sorted({t for _, t, _ in pieces if t}):
            v = np.vstack([q for _, t, q in pieces if t == tag])
            r = self._reach(tag, v)
            lo, hi = np.quantile(r, 0.02), r.max()
            root, mid = v[r <= lo + 0.08 * (hi - lo)].mean(0), v[np.abs(r - lo - 0.5 * (hi - lo)) < 0.08 * (hi - lo) + 1e-3]
            chain = self._along(root[None])
            self.bones[tag + "1"] = (max(chain, key=lambda n: chain[n][0]), root)
            self.bones[tag + "2"] = (tag + "1", mid.mean(0) if len(mid) else (root + v[r.argmax()]) / 2)
            self.limbs[tag] = (lo, hi)

    def weigh(self, tag, v):
        if self.plan == "jelly":
            return self._jelly_weights(tag, v)
        w = self._along(v)
        if tag:
            lo, hi = self.limbs[tag]
            s = (self._reach(tag, v) - lo) / (hi - lo)
            a, b = ease(0.0, 0.2, s), ease(0.35, 0.65, s)
            w = {n: x * (1 - a) for n, x in w.items()}
            w[tag + "1"], w[tag + "2"] = a * (1 - b), a * b
        return w

    def _jelly(self, pieces, loose):
        tents = np.vstack([v for _, t, v in pieces if t])
        self.rim, self.top, self.low = float(tents[:, 1].max()), float(loose[:, 1].max()), float(tents[:, 1].min())
        rad = float(np.hypot(loose[:, 0], loose[:, 2]).max())
        drop = self.rim - self.low
        for k in range(SECTORS):
            a = 2 * math.pi * k / SECTORS
            d = np.array([math.cos(a) * rad * 0.85, 0, math.sin(a) * rad * 0.85])
            at = lambda f: d + np.array([0, self.rim - drop * f, 0])
            self.bones[f"Rim{k}"] = ("Base", at(0))
            self.bones[f"Tent{k}"] = (f"Rim{k}", at(0.25))
            self.bones[f"Tip{k}"] = (f"Tent{k}", at(0.6))
        self.bones["Core1"] = ("Base", np.array([0, self.rim - 0.1 * drop, 0]))
        self.bones["Core2"] = ("Core1", np.array([0, self.rim - 0.5 * drop, 0]))

    def _jelly_weights(self, tag, v):
        f = (self.rim - v[:, 1]) / (self.rim - self.low)
        if tag == "Core":
            b = ease(0.3, 0.7, f)
            a = ease(0.0, 0.2, f)
            return {"Base": 1 - a, "Core1": a * (1 - b), "Core2": a * b}
        if tag == "Tent":  # the whole tentacle follows the sector it hangs from
            c = v[v[:, 1].argmax()]
            k = round(math.atan2(c[2], c[0]) / (2 * math.pi) * SECTORS) % SECTORS
            a, b = ease(0.1, 0.4, f), ease(0.45, 0.75, f)
            return {f"Rim{k}": 1 - a, f"Tent{k}": a * (1 - b), f"Tip{k}": a * b}
        edge = 1 - ease(0.0, 0.75, (v[:, 1] - self.rim) / (self.top - self.rim))
        q = np.mod(np.arctan2(v[:, 2], v[:, 0]) / (2 * math.pi) * SECTORS, SECTORS)
        w = {"Base": 1 - edge}
        for k in range(SECTORS):
            gap = np.abs(q - k)
            w[f"Rim{k}"] = edge * np.clip(1 - np.minimum(gap, SECTORS - gap), 0, 1)
        return w

    # --- motion ---

    def local(self, name, p):
        """(axis, angle, shift) of one bone at phase p (radians)."""
        rad, zero = math.radians, np.zeros(3)
        head, num = name.rstrip("0123456789"), name[len(name.rstrip("0123456789")) :]
        if head == "Spine":
            amp, lag, axis = WAVE[self.plan]
            n, j = len(self.joints), int(num) - 1
            return (np.array([axis == "x", axis == "y", 0], float), rad(amp) * (0.45 + 0.55 * j / max(n - 1, 1)) * math.sin(p - j * lag), zero)
        if head == "Arm":
            k, seg = int(num[0]), int(num[1])
            pos = self.bones[name][1]
            d = np.array([pos[0], 0, pos[2]]) / max(math.hypot(pos[0], pos[2]), 1e-6)
            a = rad(6) + rad(8) * math.sin(p - k * 0.8) if seg == 1 else rad(15) * math.sin(p - k * 0.8 - 0.9)
            return (np.cross(d, [0, 1, 0]), a, zero)
        if head in ("Rim", "Tent", "Tip"):
            pos = self.bones[name][1]
            r = math.hypot(pos[0], pos[2])
            d = np.array([pos[0], 0, pos[2]]) / r
            if head == "Rim":
                squeeze = 0.5 + 0.5 * math.sin(p)
                return (np.cross(d, [0, 1, 0]), 0.0, -d * r * 0.2 * squeeze - np.array([0, 0.12 * r * squeeze, 0]))
            return (np.cross(d, [0, 1, 0]), rad(9) * math.sin(p - 1.1) if head == "Tent" else rad(14) * math.sin(p - 2.1), zero)
        if head == "Core":
            return (np.array([1.0, 0, 0]), rad(5) * math.sin(p - int(num)), zero)
        if name != "Base":  # limbs: FinL1, BackR2, EarL1 ...
            limb, side, seg = name[:-2], 1 if name[-2] == "R" else -1, int(name[-1])
            a1, a2, lag = FLAP.get(self.plan + limb) or FLAP[limb]
            axis, ph = (np.array([1.0, 0, 0]), SWING[limb]) if limb in SWING else (np.array([0, 0, 1.0]), 0.0)
            return (axis, side * rad(a1 if seg == 1 else a2) * math.sin(p - ph - (seg - 1) * lag), zero)
        return (np.array([0, 1.0, 0]), 0.0, zero)

    def pose(self, p):
        """Matrix of every bone at phase p, in bone order (for skinning in previews)."""
        out = {}
        for name, (parent, pos) in self.bones.items():
            (x, y, z), a, shift = self.local(name, p)
            K = np.array([[0, -z, y], [z, 0, -x], [-y, x, 0]])
            R = np.eye(3) + math.sin(a) * K + (1 - math.cos(a)) * K @ K
            m = np.eye(4)
            m[:3, :3], m[:3, 3] = R, pos + shift - R @ pos
            out[name] = out[parent] @ m if parent else m
        return np.array(list(out.values()))

    def deform(self, v, w, p):
        M = np.einsum("vb,bij->vij", w, self.pose(p))
        return np.einsum("vij,vj->vi", M, np.column_stack([v, np.ones(len(v))]))[:, :3]
