"""Generates the Tide to Table 3D asset pack as one OBJ file.

Every asset is a set of named objects, "<Variant>_<Part>", e.g. PalmA_Trunk,
PalmA_Fronds. The game finds them by name after the file is imported into
Studio (see README, "Import the 3D assets"), colours them, and uses them in
place of the part-built versions. Units are studs. Each variant stands on
its own spot in the file; the game measures where its base is, so the
layout here does not matter.

Run:  python tools/make_assets.py  (needs numpy)
"""

import math
import os
import sys

import numpy as np

rng = np.random.default_rng(20261215)


# ---------------------------------------------------------------------------
# Mesh building
# ---------------------------------------------------------------------------

class Mesh:
    def __init__(self):
        self.v = []  # vertices
        self.f = []  # triangles (vertex indices)
        self.flat = True

    def add_vertex(self, p):
        self.v.append(np.asarray(p, dtype=float))
        return len(self.v) - 1

    def tri(self, a, b, c):
        self.f.append((a, b, c))

    def quad(self, a, b, c, d):
        self.tri(a, b, c)
        self.tri(a, c, d)

    def merge(self, other):
        off = len(self.v)
        self.v.extend(other.v)
        self.f.extend([(a + off, b + off, c + off) for a, b, c in other.f])

    def double_sided(self):
        self.f.extend([(a, c, b) for a, b, c in list(self.f)])

    def translate(self, t):
        self.v = [p + np.asarray(t) for p in self.v]
        return self


def frame_along(path):
    """Parallel-transport frames for a polyline."""
    tangents = []
    for i in range(len(path)):
        a = path[max(i - 1, 0)]
        b = path[min(i + 1, len(path) - 1)]
        t = b - a
        tangents.append(t / np.linalg.norm(t))
    up = np.array([1.0, 0, 0]) if abs(tangents[0][1]) > 0.9 else np.array([0, 1.0, 0])
    n = np.cross(tangents[0], up)
    n /= np.linalg.norm(n)
    frames = []
    for t in tangents:
        n = n - t * np.dot(n, t)
        n /= np.linalg.norm(n)
        b = np.cross(t, n)
        frames.append((n, b))
    return frames


def tube(path, radii, segments=10, cap=True, radius_fn=None):
    """A tube along `path`; radius_fn(i, angle) can wobble the surface."""
    m = Mesh()
    m.flat = False
    path = [np.asarray(p, dtype=float) for p in path]
    frames = frame_along(path)
    rings = []
    for i, p in enumerate(path):
        n, b = frames[i]
        ring = []
        for s in range(segments):
            a = 2 * math.pi * s / segments
            r = radii[i] * (radius_fn(i, a) if radius_fn else 1)
            ring.append(m.add_vertex(p + n * math.cos(a) * r + b * math.sin(a) * r))
        rings.append(ring)
    for i in range(len(rings) - 1):
        for s in range(segments):
            a, b = rings[i][s], rings[i][(s + 1) % segments]
            c, d = rings[i + 1][(s + 1) % segments], rings[i + 1][s]
            m.quad(a, b, c, d)
    if cap:
        top = m.add_vertex(path[-1])
        for s in range(segments):
            m.tri(rings[-1][s], rings[-1][(s + 1) % segments], top)
        bottom = m.add_vertex(path[0])
        for s in range(segments):
            m.tri(rings[0][(s + 1) % segments], rings[0][s], bottom)
    return m


def icosphere(subdiv):
    t = (1 + 5 ** 0.5) / 2
    verts = [(-1, t, 0), (1, t, 0), (-1, -t, 0), (1, -t, 0), (0, -1, t), (0, 1, t), (0, -1, -t), (0, 1, -t),
             (t, 0, -1), (t, 0, 1), (-t, 0, -1), (-t, 0, 1)]
    verts = [np.array(v, dtype=float) / np.linalg.norm(v) for v in verts]
    faces = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6),
             (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10),
             (8, 6, 7), (9, 8, 1)]
    for _ in range(subdiv):
        cache = {}

        def mid(a, b):
            key = (min(a, b), max(a, b))
            if key not in cache:
                p = verts[a] + verts[b]
                verts.append(p / np.linalg.norm(p))
                cache[key] = len(verts) - 1
            return cache[key]

        new = []
        for a, b, c in faces:
            ab, bc, ca = mid(a, b), mid(b, c), mid(c, a)
            new += [(a, ab, ca), (b, bc, ab), (c, ca, bc), (ab, bc, ca)]
        faces = new
    return verts, faces


def noise3(p, seed, freq):
    """Cheap smooth noise from a few random sine waves (good enough for shapes)."""
    r = np.random.default_rng(seed)
    total = 0.0
    for _ in range(5):
        d = r.normal(size=3)
        d /= np.linalg.norm(d)
        total += math.sin(np.dot(p, d) * freq * r.uniform(0.7, 1.6) + r.uniform(0, 6.28))
    return total / 5


def blob(center, radius, subdiv=2, rough=0.25, squash=(1, 1, 1), seed=0):
    """A lumpy, faceted ball: canopy clumps, bushes and rocks."""
    verts, faces = icosphere(subdiv)
    m = Mesh()
    for v in verts:
        k = 1 + rough * noise3(v, seed, 2.3) + rough * 0.5 * noise3(v, seed + 1, 5.1)
        m.add_vertex(np.asarray(center) + v * radius * k * np.asarray(squash))
    for a, b, c in faces:
        m.tri(a, b, c)
    return m


def leaf_strip(points, widths, side_dir, droop, tip_down=0.0):
    """A long leaf blade as a strip of quads, folded into a shallow V, double-sided."""
    m = Mesh()
    left, mid, right = [], [], []
    for i, p in enumerate(points):
        w = widths[i]
        s = side_dir[i]
        down = np.array([0, -droop * w, 0])
        left.append(m.add_vertex(p - s * w + down))
        mid.append(m.add_vertex(p))
        right.append(m.add_vertex(p + s * w + down))
    for i in range(len(points) - 1):
        m.quad(left[i], left[i + 1], mid[i + 1], mid[i])
        m.quad(mid[i], mid[i + 1], right[i + 1], right[i])
    m.double_sided()
    return m


# ---------------------------------------------------------------------------
# Assets
# ---------------------------------------------------------------------------

def palm(height, lean, fronds_n, seed):
    r = np.random.default_rng(seed)
    yaw = r.uniform(0, 2 * math.pi)
    lean_dir = np.array([math.cos(yaw), 0, math.sin(yaw)])
    # curved trunk: leans out, then curves back up toward the light
    path, radii = [], []
    n = 22
    for i in range(n + 1):
        t = i / n
        bend = lean * (t * 1.6 - t * t * 0.9)
        path.append(lean_dir * bend + np.array([0, height * t, 0]))
        radii.append(0.95 - 0.35 * t + (0.35 if i == 0 else 0))
    ring_bumps = lambda i, a: 1 + 0.06 * (1 if i % 2 == 0 else -1)
    trunk = tube(path, radii, segments=12, radius_fn=ring_bumps)
    crown = path[-1]
    # a little fibrous boot at the crown
    trunk.merge(blob(crown + np.array([0, 0.3, 0]), 0.9, 1, 0.2, (1, 0.8, 1), seed + 7))

    fronds = Mesh()
    for k in range(fronds_n):
        a = 2 * math.pi * k / fronds_n + r.uniform(-0.2, 0.2)
        d = np.array([math.cos(a), 0, math.sin(a)])
        side = np.cross(d, [0, 1, 0])
        up_angle = r.uniform(0.15, 0.75) if k % 3 else r.uniform(0.7, 1.1)
        length = r.uniform(7.5, 10)
        pts, widths, sides = [], [], []
        for i in range(15):
            t = i / 14
            # rises, then droops under its own weight
            y = math.sin(up_angle) * length * t - (length * 0.75) * t * t
            pts.append(crown + d * math.cos(up_angle * 0.6) * length * t + np.array([0, y + 0.4, 0]))
            widths.append(1.6 * math.sin(math.pi * min(1, t * 1.15)) + 0.05)
            sides.append(side)
        fronds.merge(leaf_strip(pts, widths, sides, droop=0.55))
    # one or two dead fronds hanging down the trunk
    for k in range(r.integers(1, 3)):
        a = r.uniform(0, 2 * math.pi)
        d = np.array([math.cos(a), 0, math.sin(a)])
        side = np.cross(d, [0, 1, 0])
        pts = [crown + d * 0.8 * t + np.array([0, -5.5 * t, 0]) for t in np.linspace(0, 1, 6)]
        fronds_dead = leaf_strip(pts, [0.2, 0.6, 0.7, 0.6, 0.4, 0.1], [side] * 6, droop=0.3)
        fronds_dead_name = None  # merged into trunk colour group below
        trunk.merge(fronds_dead)
    nuts = Mesh()
    for k in range(r.integers(3, 6)):
        a = k * 1.9
        nuts.merge(blob(crown + np.array([math.cos(a) * 0.7, -0.6 - (k % 2) * 0.3, math.sin(a) * 0.7]), 0.42, 1, 0.08, (1, 1.1, 1), seed + 20 + k))
    return {"Trunk": trunk, "Fronds": fronds, "Coconuts": nuts}


def branch_tree(seed, trunk_h, spread, canopy_r, clumps):
    r = np.random.default_rng(seed)
    wood = Mesh()
    leaves = Mesh()
    # trunk with root flare
    path = [np.array([r.normal() * 0.3 * t, trunk_h * t, r.normal() * 0.3 * t]) for t in np.linspace(0, 1, 9)]
    radii = [1.6 - 0.8 * t + (0.9 if t < 0.1 else 0) for t in np.linspace(0, 1, 9)]
    flare = lambda i, a: 1 + (0.35 * max(0, math.cos(a * 5)) if i < 2 else 0)
    wood.merge(tube(path, radii, segments=12, radius_fn=flare))
    top = path[-1]
    ends = [top + np.array([0, 2.5, 0])]
    for b in range(r.integers(3, 6)):
        a = 2 * math.pi * b / 4.5 + r.uniform(-0.4, 0.4)
        d = np.array([math.cos(a), 0, math.sin(a)])
        start = top - np.array([0, r.uniform(0, trunk_h * 0.3), 0])
        mid = start + d * spread * 0.5 + np.array([0, spread * 0.45, 0])
        end = start + d * spread + np.array([0, spread * 0.6, 0])
        wood.merge(tube([start, mid, end], [0.6, 0.4, 0.2], segments=7))
        ends.append(end)
    # leafy clumps around each branch end, plus a few filling the middle
    for i in range(clumps):
        c = ends[i % len(ends)] + r.normal(size=3) * np.array([canopy_r * 0.35, canopy_r * 0.2, canopy_r * 0.35])
        leaves.merge(blob(c, canopy_r * r.uniform(0.45, 0.7), 2, 0.22, (1, 0.75, 1), seed + 100 + i))
    return {"Trunk": wood, "Leaves": leaves}


def kapok(seed):
    r = np.random.default_rng(seed)
    wood = Mesh()
    leaves = Mesh()
    h = 34
    path = [np.array([0, h * t, 0]) for t in np.linspace(0, 1, 12)]
    radii = [2.2 - 0.9 * t for t in np.linspace(0, 1, 12)]

    def buttress(i, a):
        fin = max(0, math.cos(a * 5)) ** 3
        return 1 + fin * 1.6 * max(0, 1 - i / 3.5)

    wood.merge(tube(path, radii, segments=20, radius_fn=buttress))
    top = path[-1]
    for b in range(6):
        a = 2 * math.pi * b / 6 + r.uniform(-0.3, 0.3)
        d = np.array([math.cos(a), 0, math.sin(a)])
        mid = top + d * 6 + np.array([0, 3, 0])
        end = top + d * 13 + np.array([0, 4, 0])
        wood.merge(tube([top - np.array([0, 2, 0]), mid, end], [0.9, 0.6, 0.3], segments=8))
        for j in range(3):
            c = end + r.normal(size=3) * np.array([3, 1, 3])
            leaves.merge(blob(c, r.uniform(4.5, 6.5), 2, 0.2, (1, 0.55, 1), seed + 200 + b * 3 + j))
    return {"Trunk": wood, "Leaves": leaves}


def bush(seed, size):
    r = np.random.default_rng(seed)
    leaves = Mesh()
    for i in range(r.integers(4, 7)):
        c = np.array([r.normal() * size * 0.35, size * r.uniform(0.25, 0.55), r.normal() * size * 0.35])
        leaves.merge(blob(c, size * r.uniform(0.35, 0.55), 2, 0.25, (1, 0.8, 1), seed + i))
    return {"Leaves": leaves}


def rock(seed, size, squash):
    m = blob(np.array([0, size * squash[1] * 0.55, 0]), size, 2, 0.32, squash, seed)
    return {"Rock": m}


def banana(seed):
    r = np.random.default_rng(seed)
    stem = tube([np.array([0, y, 0]) for y in np.linspace(0, 7, 6)], [0.65, 0.6, 0.55, 0.5, 0.45, 0.4], segments=10)
    leaves = Mesh()
    crown = np.array([0, 6.8, 0])
    for k in range(7):
        a = k * 0.9 + r.uniform(-0.2, 0.2)
        d = np.array([math.cos(a), 0, math.sin(a)])
        side = np.cross(d, [0, 1, 0])
        up = r.uniform(0.6, 1.1)
        length = r.uniform(6, 8)
        pts, widths = [], []
        for i in range(12):
            t = i / 11
            y = math.sin(up) * length * t - length * 0.8 * t * t
            pts.append(crown + d * length * t * 0.9 + np.array([0, y, 0]))
            widths.append(1.2 * math.sin(math.pi * min(1, 0.15 + t * 0.9)) + 0.1)
        leaves.merge(leaf_strip(pts, widths, [side] * 12, droop=0.25))
    return {"Trunk": stem, "Leaves": leaves}


# Building pieces: unit-sized panels the game stretches to fit (1 x 1 x 1 stud box).

def tin_sheet():
    """Corrugated metal: a wavy sheet with a thin back, waves along X."""
    m = Mesh()
    m.flat = False
    waves, steps = 16, 128
    top, bottom = [], []
    for i in range(steps + 1):
        x = -0.5 + i / steps
        y = 0.25 * math.sin(i / steps * waves * 2 * math.pi)
        top.append((m.add_vertex((x, y + 0.25, -0.5)), m.add_vertex((x, y + 0.25, 0.5))))
        bottom.append((m.add_vertex((x, y - 0.25, -0.5)), m.add_vertex((x, y - 0.25, 0.5))))
    for i in range(steps):
        m.quad(top[i][0], top[i][1], top[i + 1][1], top[i + 1][0])
        m.quad(bottom[i][0], bottom[i + 1][0], bottom[i + 1][1], bottom[i][1])
    # ends
    for i in range(steps):
        m.quad(top[i][0], top[i + 1][0], bottom[i + 1][0], bottom[i][0])
        m.quad(top[i][1], bottom[i][1], bottom[i + 1][1], top[i + 1][1])
    m.double_sided()
    return {"Panel": m}


def shingle_sheet():
    """Rows of overlapping shingles, stepping down along Z."""
    m = Mesh()
    rows, cols = 8, 10
    for row in range(rows):
        z0 = -0.5 + row / rows
        for col in range(cols):
            x0 = -0.5 + (col + (0.5 if row % 2 else 0)) / cols
            x1 = x0 + 1 / cols * 0.94
            if x1 > 0.5:
                x1 = 0.5
            if x0 >= 0.5:
                continue
            jitter = rng.uniform(-0.05, 0.05)
            z1 = z0 + 1.35 / rows
            y_hi, y_lo = 0.5, -0.5
            # each shingle is a tilted slab: thick at its lower edge
            a = m.add_vertex((x0, y_lo + 0.2 + jitter, min(z1, 0.5)))
            b = m.add_vertex((x1, y_lo + 0.2 + jitter, min(z1, 0.5)))
            c = m.add_vertex((x1, y_hi, z0))
            d = m.add_vertex((x0, y_hi, z0))
            a2 = m.add_vertex((x0, y_lo, min(z1, 0.5)))
            b2 = m.add_vertex((x1, y_lo, min(z1, 0.5)))
            m.quad(a, b, c, d)  # top face
            m.quad(a2, b2, b, a)  # thick front edge
            m.quad(a2, a, d, d)
            m.quad(b2, c, b, b)
    m.double_sided()
    return {"Panel": m}


def write_obj(path, objects):
    lines = ["# Tide to Table asset pack. Units: studs. Generated by tools/make_assets.py"]
    base = 1
    for name, mesh in objects:
        lines.append(f"o {name}")
        verts = mesh.v
        if mesh.flat:
            # duplicate vertices per face so the importer gives crisp facets
            for a, b, c in mesh.f:
                for i in (a, b, c):
                    p = verts[i]
                    lines.append(f"v {p[0]:.4f} {p[1]:.4f} {p[2]:.4f}")
            for k in range(len(mesh.f)):
                i = base + k * 3
                lines.append(f"f {i} {i + 1} {i + 2}")
            base += len(mesh.f) * 3
        else:
            for p in verts:
                lines.append(f"v {p[0]:.4f} {p[1]:.4f} {p[2]:.4f}")
            for a, b, c in mesh.f:
                lines.append(f"f {a + base} {b + base} {c + base}")
            base += len(verts)
    with open(path, "w") as fh:
        fh.write("\n".join(lines) + "\n")


def main(out_path):
    assets = []
    assets.append(("PalmA", palm(22, 3.5, 11, 1)))
    assets.append(("PalmB", palm(26, 6.5, 12, 2)))
    assets.append(("PalmC", palm(18, 2.0, 10, 3)))
    assets.append(("BroadleafA", branch_tree(11, 11, 7, 6.5, 10)))
    assets.append(("BroadleafB", branch_tree(12, 13, 8, 7, 12)))
    assets.append(("BroadleafC", branch_tree(13, 9, 6, 5.5, 9)))
    assets.append(("KapokA", kapok(21)))
    assets.append(("BushA", bush(31, 4)))
    assets.append(("BushB", bush(32, 3.2)))
    assets.append(("BananaA", banana(41)))
    assets.append(("RockA", rock(51, 3, (1.2, 0.7, 1))))
    assets.append(("RockB", rock(52, 3, (1, 0.9, 0.8))))
    assets.append(("RockC", rock(53, 3, (1.4, 0.55, 1.1))))
    assets.append(("RoofTin", tin_sheet()))
    assets.append(("RoofShingle", shingle_sheet()))

    objects = []
    for i, (variant, parts) in enumerate(assets):
        offset = np.array([(i % 5) * 60.0, 0, (i // 5) * 60.0])
        for part_name, mesh in parts.items():
            if not mesh.f:
                continue
            mesh.translate(offset)
            objects.append((f"{variant}_{part_name}", mesh))
            print(f"{variant}_{part_name}: {len(mesh.f)} triangles")
    write_obj(out_path, objects)
    print("wrote", out_path)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "assets", "TideToTable_Assets.obj"))
