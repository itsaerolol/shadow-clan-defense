"""Generates src/shared/MapArtData.luau: the dressing list for map 1 (m3-spec 4.2, world-pass 2.10).

The lane is sampled from the road in src/shared/maps/crow_pine_pass.luau, so it cannot drift.
One seeded run (random.Random(3)); the result is written as literals so positions never shift.
Rules: no blocker within 3 studs of the lane edge or 10 of spawn; trees 6 from the lane edge;
nothing on the shrine yard, gates, torii or portal; nothing inside the Knot but its pine; the
gate corner and the starter spots stay open. After generating, the kill zones (d 50 to 85 and
170 to 205) must keep 6 legal unit spots per side within 16 studs.

Run from the repo root:  python art/studio-world/gen_map_art.py
"""
import math
import random
import re

MAP = open("src/shared/maps/crow_pine_pass.luau", encoding="utf-8").read()
NUM = r"(-?\d+(?:\.\d+)?)"
V3 = r"V\(\s*" + NUM + r",\s*0,\s*" + NUM + r"\s*\)"


def read_road():
    road = MAP[MAP.index("road = {"):MAP.index("laneWidth")]
    start = tuple(float(v) for v in re.search(r"start = " + V3, road).groups())
    heading = float(re.search(r"heading = " + NUM, road).group(1))
    pieces = [(float(a), float(b)) for a, b in re.findall(r"\{\s*" + NUM + r",\s*" + NUM + r"\s*\}", road[road.index("pieces"):])]
    return start, heading, pieces


def advance(x, z, th, length, turn):
    if turn == 0:
        return x + length * math.cos(th), z + length * math.sin(th), th
    r = length / turn
    return x + r * (math.sin(th + turn) - math.sin(th)), z + r * (math.cos(th) - math.cos(th + turn)), th + turn


(START, HEADING, PIECES) = read_road()
SEGS, TOTAL = [], 0.0
x, z, th = START[0], START[1], math.radians(HEADING)
for length, turn in PIECES:
    turn = math.radians(turn)
    SEGS.append((TOTAL, x, z, th, length, turn))
    x, z, th = advance(x, z, th, length, turn)
    TOTAL += length


def point_at(d):
    """The point and unit direction at road distance d."""
    d = max(0.0, min(TOTAL, d))
    for d0, x, z, th, length, turn in reversed(SEGS):
        if d >= d0:
            part = d - d0
            px, pz, h = advance(x, z, th, part, turn * part / length)
            return (px, pz), (math.cos(h), math.sin(h))


N = int(math.floor(TOTAL / 2 + 0.5))
LANE = [point_at(i * TOTAL / N)[0] for i in range(N + 1)]
LANE_HALF = 3.5          # visual half width (7 wide)
RULE_CLEAR = 3 + 2.0     # laneWidth/2 + PLACE.laneClearance (Placement.check)
BOUNDS = (-70, 50, -100, 40)  # minX, maxX, minZ, maxZ
GATES = [(float(a), float(b)) for a, b in re.findall(r"pos = " + V3 + r", startHp", MAP)]
GATE_CLEAR = 5           # Config.GATE_CLEAR
SPAWN = tuple(float(v) for v in re.search(r"spawn = " + V3, MAP).groups())
BASE = tuple(float(v) for v in re.search(r'name = "Clan Shrine", pos = ' + V3, MAP).groups())
NO_BUILD = [((float(a), float(b)), float(r)) for a, b, r in re.findall(r"\{ pos = " + V3 + r", radius = " + NUM, MAP)]
YARD = (BASE[0] - 15, BASE[0] + 15, BASE[1], BASE[1] + 24)  # shrine yard box
TORII_AT = point_at(TOTAL - 5)[0]  # the clan torii stands across the last straight
TORII = [(TORII_AT[0] - 6.5, TORII_AT[1]), (TORII_AT[0] + 6.5, TORII_AT[1])]
PORTAL = (START[0], START[1] - 2)
# The Knot: the loop between the two passes of the crossing (world-pass 2.6, 2.7).
KNOT = [point_at(100.84 + k * (189.16 - 100.84) / 60)[0] for k in range(61)]
# Landmark pines (world-pass 4.1.1, 4.4): the Knot Pine, one behind the hut, one west of the portal.
LANDMARKS = [NO_BUILD[2][0], (-19.0, 47.0), (-66.0, -57.0)]
# Starter spots (world-pass 2.10): (d, side, off). Side -1 is the walker's left.
SPOTS = [(70, 1, 7), (72, -1, 7), (110, -1, 8), (132, -1, 7), (158, -1, 7), (178, 1, 8), (196, 1, 8), (214, -1, 8)]


def beside(d, side, off):
    (px, pz), (ux, uz) = point_at(d)
    return (px - uz * side * off, pz + ux * side * off)


STARTER = [beside(*s) for s in SPOTS]
QUEUES = [[point_at(g - 10 + k * 0.5)[0] for k in range(16)] for g in (85, 205)]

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


def inside_knot(p):
    hit = False
    for i in range(len(KNOT)):
        a, b = KNOT[i - 1], KNOT[i]
        if (a[1] > p[1]) != (b[1] > p[1]) and p[0] < a[0] + (p[1] - a[1]) / (b[1] - a[1]) * (b[0] - a[0]):
            hit = not hit
    return hit


def in_gate_corner(p):
    return all(min(dist(p, q) for q in queue) <= 17 for queue in QUEUES)


def in_box(p, box, pad=0):
    return box[0] - pad <= p[0] <= box[1] + pad and box[2] - pad <= p[1] <= box[3] + pad


blockers = []  # (x, z, r)
items = []


def free_for_blocker(p, r, lane_gap=3.0):
    if lane_dist(p) < LANE_HALF + lane_gap + r:
        return False
    if inside_knot(p) or in_gate_corner(p):
        return False
    if any(dist(p, q) < r + 2.5 for q in STARTER):
        return False
    if any(dist(p, q) < 3 + r + 1.5 for q in LANDMARKS):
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


def tree(p, variant):
    r = 1.5
    if lane_dist(p) < LANE_HALF + 6 + r or not free_for_blocker(p, r):
        return None
    blockers.append((p[0], p[1], r))
    return {"kind": "tree", "x": p[0], "z": p[1], "rot": rng.uniform(0, 360), "scale": rng.uniform(0.9, 1.15), "block": r,
            "variant": variant}


def pebble(p):
    if lane_dist(p) < LANE_HALF + 0.8 or in_box(p, YARD, 1) or dist(p, SPAWN) < 6:
        return None
    return {"kind": "pebble", "x": p[0], "z": p[1], "rot": rng.uniform(0, 360), "scale": rng.uniform(1.5, 3)}


# Landmarks first (their places are fixed), then boulders and ledges, then the filler clumps
# (world-pass 4.4: 4 A, 4 B, 3 C, most against the edges), then the rest.
for p in LANDMARKS:
    blockers.append((p[0], p[1], 3))
    items.append({"kind": "pine", "x": p[0], "z": p[1], "rot": rng.uniform(0, 360), "scale": 1.15, "block": 3,
                  "variant": "meadow_pine", "landmark": True})
sample(3, "ledge", ledge)
sample(16, "boulder", boulder)
for variant, edge, inner in (("A", 3, 1), ("B", 3, 1), ("C", 2, 1)):
    got = sample(edge, "tree", lambda p: tree(p, variant), near_edge=14)
    got += sample(edge + inner - got, "tree", lambda p: tree(p, variant))
    assert got == edge + inner, "not enough room for trees"
sample(30, "pebble", pebble)

# Fences: outside of the big bends, then plateau-edge runs. Posts block 1 stud per 4 studs.
fences = []
for d0, _, _, _, length, turn in SEGS:
    if abs(math.degrees(turn)) < 55:
        continue
    (px, pz), (ux, uz) = point_at(d0 + length / 2)
    out = (uz, -ux) if turn > 0 else (-uz, ux)  # away from the bend's centre
    centre = (px + out[0] * 11, pz + out[1] * 11)
    # A run along the road: CFrame.Angles(0, rot, 0) turns +X to (cos rot, -sin rot).
    rot = math.degrees(math.atan2(-uz, ux))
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
    if any(dist(p, c) < r for c, r in NO_BUILD):
        return False
    if any(dist(p, g) < GATE_CLEAR for g in GATES):
        return False
    if any(dist(p, (b[0], b[1])) < b[2] + 1 for b in blockers):
        return False
    return True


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
z2 = zone_spots(170, 205)
print("kill zone spots (left, right):", z1, z2)
assert min(z1) >= 6 and min(z2) >= 6, "kill zones lost legal spots"
for spec, p in zip(SPOTS, STARTER):
    assert legal(p), "starter spot %s at (%.1f, %.1f) is not legal" % (spec, p[0], p[1])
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
    "-- `variant`: the tree's build in shared/Trees (world-pass 4.2). `landmark`: a big pine to steer by.",
    "-- Placement.check refuses a spot within block + 1 of any blocker (code BLOCKED).",
    "local M = {}",
    "",
    "M.items = {",
]
for i in items:
    keys = ["kind", "x", "z", "rot", "scale"] + [k for k in ("block", "moss", "tone", "style", "variant", "landmark") if k in i]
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
