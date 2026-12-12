"""Generates src/shared/MapArtData.luau: the dressing list for map 1 (m3-spec 4.2).

One seeded run (random.Random(3)); the result is written as literals so positions never shift.
Rules: no blocker within 3 studs of the lane edge, 8 of a pad centre, 10 of spawn; trees 6
from the lane edge; nothing on the shrine yard, gates, torii or portal. After generating, the
kill zones (d 50 to 85 and 115 to 150) must keep 6 legal unit spots per side within 16 studs.

Run from the repo root:  python art/studio-world/gen_map_art.py
"""
import math
import random

LANE = [(-40, -90), (-40, -50), (20, -50), (20, -10), (-10, -10), (-10, 25)]
LANE_HALF = 3.5          # visual half width (7 wide)
RULE_CLEAR = 3 + 2.0     # laneWidth/2 + PLACE.laneClearance (Placement.check)
BOUNDS = (-70, 50, -100, 40)  # minX, maxX, minZ, maxZ
PADS = [(5, -40), (5, -60), (10, -20), (10, 0)]
GATES = [(5, -50), (10, -10)]
GATE_CLEAR = 5           # Config.GATE_CLEAR
SPAWN = (0, 0)
NO_BUILD = [((-10, 29), 9), ((-40, -92), 6)]
YARD = (-25, 5, 25, 49)  # shrine yard box
TORII = [(-16.5, 14), (-3.5, 14)]
PORTAL = (-40, -92)

rng = random.Random(3)


def seg_dist(p, a, b):
    ax, az = a
    bx, bz = b
    px, pz = p
    dx, dz = bx - ax, bz - az
    t = max(0.0, min(1.0, ((px - ax) * dx + (pz - az) * dz) / (dx * dx + dz * dz)))
    cx, cz = ax + dx * t, az + dz * t
    return math.hypot(px - cx, pz - cz)


def lane_dist(p):
    return min(seg_dist(p, LANE[i - 1], LANE[i]) for i in range(1, len(LANE)))


def dist(a, b):
    return math.hypot(a[0] - b[0], a[1] - b[1])


def in_box(p, box, pad=0):
    return box[0] - pad <= p[0] <= box[1] + pad and box[2] - pad <= p[1] <= box[3] + pad


blockers = []  # (x, z, r)
items = []


def free_for_blocker(p, r, lane_gap=3.0):
    if lane_dist(p) < LANE_HALF + lane_gap + r:
        return False
    if any(dist(p, q) < 8 + r for q in PADS):
        return False
    if any(dist(p, g) < 9 + r for g in GATES):
        return False
    if dist(p, SPAWN) < 10 + r:
        return False
    if in_box(p, YARD, r + 2):
        return False
    if any(dist(p, t) < 3 + r for t in TORII):
        return False
    if dist(p, PORTAL) < 9 + r:
        return False
    if any(dist(p, (b[0], b[1])) < b[2] + r + 1.5 for b in blockers):
        return False
    return True


def inside(p, margin=0):
    return BOUNDS[0] + margin <= p[0] <= BOUNDS[1] - margin and BOUNDS[2] + margin <= p[1] <= BOUNDS[3] - margin


def sample(n, kind, make, tries=4000, near_edge=None):
    got = 0
    for _ in range(tries):
        if got >= n:
            break
        x = rng.uniform(BOUNDS[0] + 2, BOUNDS[1] - 2)
        z = rng.uniform(BOUNDS[2] + 2, BOUNDS[3] - 2)
        if near_edge is not None:
            edge = min(x - BOUNDS[0], BOUNDS[1] - x, z - BOUNDS[2], BOUNDS[3] - z)
            if edge > near_edge:
                continue
        item = make((x, z))
        if item:
            items.append(item)
            got += 1
    return got


def boulder(p):
    s = rng.uniform(5, 12)
    r = s * 0.55
    if not free_for_blocker(p, r):
        return None
    blockers.append((p[0], p[1], r))
    return {"kind": "boulder", "x": p[0], "z": p[1], "rot": rng.uniform(0, 360), "scale": s, "block": r,
            "moss": rng.random() < 0.25, "tone": 2 if rng.random() < 0.3 else 1}


def ledge(p):
    r = 6.5
    if not free_for_blocker(p, r):
        return None
    blockers.append((p[0], p[1], r))
    return {"kind": "ledge", "x": p[0], "z": p[1], "rot": rng.uniform(0, 360), "scale": 1, "block": r}


def tree(p, pine=False):
    r = 1.5
    if lane_dist(p) < LANE_HALF + 6 + r or not free_for_blocker(p, r):
        return None
    blockers.append((p[0], p[1], r))
    return {"kind": "pine" if pine else "tree", "x": p[0], "z": p[1], "rot": rng.uniform(0, 360), "scale": rng.uniform(0.9, 1.15), "block": r}


def pebble(p):
    if lane_dist(p) < LANE_HALF + 0.8 or in_box(p, YARD, 1) or dist(p, SPAWN) < 6:
        return None
    return {"kind": "pebble", "x": p[0], "z": p[1], "rot": rng.uniform(0, 360), "scale": rng.uniform(1.5, 3)}


# Boulders and ledges first (largest), then trees (8 against the edges, 4 inside), then the rest.
sample(3, "ledge", ledge)
sample(16, "boulder", boulder)
n_edge = sample(8, "tree", lambda p: tree(p, pine=len([i for i in items if i["kind"] == "pine"]) < 4), near_edge=14)
sample(12 - n_edge, "tree", lambda p: tree(p, pine=len([i for i in items if i["kind"] == "pine"]) < 4))
sample(30, "pebble", pebble)

# Fences: outside of the four bends, then plateau-edge runs. Posts block 1 stud per 4 studs.
fences = []
for i in range(1, len(LANE) - 1):
    a, b, c = LANE[i - 1], LANE[i], LANE[i + 1]
    u1 = ((b[0] - a[0]), (b[1] - a[1]))
    u2 = ((c[0] - b[0]), (c[1] - b[1]))
    l1, l2 = math.hypot(*u1), math.hypot(*u2)
    u1 = (u1[0] / l1, u1[1] / l1)
    u2 = (u2[0] / l2, u2[1] / l2)
    out = (u1[0] - u2[0], u1[1] - u2[1])  # outside of the bend
    lo = math.hypot(*out)
    out = (out[0] / lo, out[1] / lo)
    centre = (b[0] + out[0] * 11, b[1] + out[1] * 11)
    # Run direction (cos rot, -sin rot) is across the outward diagonal (CFrame.Angles(0, rot, 0)).
    perp = (-out[1], out[0])
    rot = math.degrees(math.atan2(-perp[1], perp[0]))
    fences.append((centre, rot, rng.choice([10, 12]), rng.choice(["rail", "bamboo"])))
placed_fences = []


def try_fence(centre, rot, length, style):
    cx, cz = centre
    pts = []
    n = max(2, int(length // 4) + 1)
    for k in range(n):
        t = (k / (n - 1) - 0.5) * length
        px = cx + math.cos(math.radians(rot)) * t
        pz = cz - math.sin(math.radians(rot)) * t
        if not free_for_blocker((px, pz), 1.0) or not inside((px, pz), -5):
            return False
        pts.append((px, pz))
    for px, pz in pts:
        blockers.append((px, pz, 1.0))
    items.append({"kind": "fence", "x": cx, "z": cz, "rot": rot, "scale": length, "style": style, "block": 1.0})
    placed_fences.append(centre)
    return True


for _ in range(3000):
    if len(fences) >= 30:
        break
    x = rng.uniform(BOUNDS[0] - 4, BOUNDS[1] + 4)
    z = rng.uniform(BOUNDS[2] - 4, BOUNDS[3] + 4)
    edge = min(x - BOUNDS[0], BOUNDS[1] - x, z - BOUNDS[2], BOUNDS[3] - z)
    if edge > 5 or edge < -4:
        continue
    # Run along the nearest edge.
    if edge in (x - BOUNDS[0], BOUNDS[1] - x):
        rot = 90  # along Z
    else:
        rot = 0  # along X
    fences.append(((x, z), rot, rng.choice([8, 12, 16]), rng.choice(["rail", "picket", "bamboo", "spike"])))
for centre, rot, length, style in fences:
    if len(placed_fences) >= 10:
        break
    if any(dist(centre, c) < 14 for c in placed_fences):
        continue
    try_fence(centre, rot, length, style)

# Tufts near rocks and fences, never on the path.
anchors = [i for i in items if i["kind"] in ("boulder", "fence", "ledge", "tree")]
got = 0
for _ in range(2000):
    if got >= 24:
        break
    a = rng.choice(anchors)
    p = (a["x"] + rng.uniform(-7, 7), a["z"] + rng.uniform(-7, 7))
    if lane_dist(p) < LANE_HALF + 1 or not inside(p, -4) or any(dist(p, (b[0], b[1])) < b[2] for b in blockers):
        continue
    items.append({"kind": "tuft", "x": p[0], "z": p[1], "rot": rng.uniform(0, 360), "scale": rng.uniform(0.8, 1.2)})
    got += 1

# Patches: light ones anywhere, dark ones under tree clumps.
for _ in range(8):
    items.append({"kind": "patch", "x": rng.uniform(-62, 42), "z": rng.uniform(-96, 34), "rot": 0, "scale": rng.uniform(14, 30), "tone": 1})
trees = [i for i in items if i["kind"] in ("tree", "pine")]
for t in rng.sample(trees, min(5, len(trees))):
    items.append({"kind": "patch", "x": t["x"] + rng.uniform(-2, 2), "z": t["z"] + rng.uniform(-2, 2), "rot": 0, "scale": rng.uniform(12, 18), "tone": 2})


# ── Kill zone check (Placement rules plus blockers + 1) ──────────────────────
def legal(p):
    if not (BOUNDS[0] <= p[0] <= BOUNDS[1] and BOUNDS[2] <= p[1] <= BOUNDS[3]):
        return False
    if lane_dist(p) < RULE_CLEAR:
        return False
    if any(dist(p, q) < 8 for q in PADS):
        return False
    if any(dist(p, c) < r for c, r in NO_BUILD):
        return False
    if any(dist(p, g) < GATE_CLEAR for g in GATES):
        return False
    if any(dist(p, (b[0], b[1])) < b[2] + 1 for b in blockers):
        return False
    return True


def point_at(d):
    acc = 0
    for i in range(1, len(LANE)):
        a, b = LANE[i - 1], LANE[i]
        L = dist(a, b)
        if acc + L >= d:
            t = (d - acc) / L
            return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t), ((b[0] - a[0]) / L, (b[1] - a[1]) / L)
        acc += L
    return LANE[-1], (0, 1)


def zone_spots(d0, d1):
    sides = {1: [], -1: []}
    cand = []
    for gx in range(-75, 56):
        for gz in range(-105, 46):
            p = (gx, gz)
            if lane_dist(p) > 16 or not legal(p):
                continue
            # nearest lane d in [d0, d1] and its side
            best = None
            for k in range(int(d0), int(d1) + 1):
                q, u = point_at(k)
                dd = dist(p, q)
                if best is None or dd < best[0]:
                    best = (dd, q, u)
            if best[0] > 16:
                continue
            _, q, u = best
            cross = u[0] * (p[1] - q[1]) - u[1] * (p[0] - q[0])
            cand.append((1 if cross > 0 else -1, p))
    for side, p in cand:
        if all(dist(p, o) >= 3 for o in sides[side]):
            sides[side].append(p)
    return len(sides[1]), len(sides[-1])


z1 = zone_spots(50, 85)
z2 = zone_spots(115, 150)
print("kill zone spots (left, right):", z1, z2)
assert min(z1) >= 6 and min(z2) >= 6, "kill zones lost legal spots"
counts = {}
for i in items:
    counts[i["kind"]] = counts.get(i["kind"], 0) + 1
print("counts:", counts, "blockers:", len(blockers))


def fmt(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, str):
        return '"%s"' % v
    if isinstance(v, int):
        return str(v)
    return ("%.2f" % v).rstrip("0").rstrip(".")


lines = [
    "-- Map 1 dressing, generated by art/studio-world/gen_map_art.py (random.Random(3)) and stored as",
    "-- literals so positions never shift (m3-spec 4.2). Do not edit by hand: change the script and rerun.",
    "-- kind: boulder | ledge | tree | pine | pebble | fence | tuft | patch. `block`: blocker radius in studs.",
    "-- Placement.check refuses a spot within block + 1 of any blocker (code BLOCKED).",
    "local M = {}",
    "",
    "M.items = {",
]
for i in items:
    keys = ["kind", "x", "z", "rot", "scale"] + [k for k in ("block", "moss", "tone", "style") if k in i]
    lines.append("\t{ " + ", ".join("%s = %s" % (k, fmt(i[k])) for k in keys) + " },")
lines.append("}")
lines.append("")
lines.append("-- Blocker circles { x, z, r } from the items above (fence runs give one per post).")
lines.append("M.blockers = {")
for b in blockers:
    lines.append("\t{ %s, %s, %s }," % (fmt(b[0]), fmt(b[1]), fmt(b[2])))
lines.append("}")
lines.append("")
lines.append("return M")
open("src/shared/MapArtData.luau", "w", newline="").write("\n".join(lines) + "\n")
print("wrote", len(items), "items")
