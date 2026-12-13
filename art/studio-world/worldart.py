"""Shared helpers for the map 2 and 3 dressing generators (world-pass-spec 2.7, 4.3).

- The spec's roads, sampled at 2 studs, so dressing keeps off the lane.
- A port of Placement.check and of the D3 spot counts, so a run shows the effect of the blockers.
- The writer for src/shared/mapart/<id>.luau and a top-down preview PNG (needs Pillow).

Map data here copies world-pass-spec 2.7. Change both together.
"""
import math
import os

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))

STEP = 2.0
LANE_WIDTH = 6
LANE_CLEAR = LANE_WIDTH / 2 + 2.0  # Config.PLACE.laneClearance
GATE_CLEAR = 5  # Config.GATE_CLEAR
QUEUE = (2.5, 2.5, 4)  # Config.GATE_STOP: distance, rowDepth, rows


# ── Roads ──────────────────────────────────────────────────────────────────
def pose(start, heading, pieces, d):
    """Point and unit direction at distance d. Turn is in degrees, positive turns right."""
    x, z = start
    th = math.radians(heading)
    left = d
    for length, turn in pieces:
        part = min(left, length)
        tn = math.radians(turn) * (part / length)
        if turn == 0:
            x += part * math.cos(th)
            z += part * math.sin(th)
        else:
            r = part / tn if tn else 0
            if tn:
                x += r * (math.sin(th + tn) - math.sin(th))
                z += r * (math.cos(th) - math.cos(th + tn))
                th += tn
        left -= part
        if left <= 1e-9:
            break
    return (x, z), (math.cos(th), math.sin(th))


class Lane:
    def __init__(self, lane_id, start, heading, pieces):
        self.id = lane_id
        self.start, self.heading, self.pieces = start, heading, pieces
        self.total = sum(p[0] for p in pieces)
        n = round(self.total / STEP)
        self.points = [pose(start, heading, pieces, self.total * i / n)[0] for i in range(n + 1)]

    def pose(self, d):
        return pose(self.start, self.heading, self.pieces, d)

    def at(self, d):
        """The point at distance d along the sampled polyline, as the checks read it."""
        acc = 0.0
        for a, b in zip(self.points, self.points[1:]):
            seg = math.dist(a, b)
            if acc + seg >= d:
                t = (d - acc) / seg
                return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)
            acc += seg
        return self.points[-1]

    def beside(self, d, side, off):
        """`off` studs to the walker's left (-1) or right (+1) of the road at d."""
        (x, z), (ux, uz) = self.pose(d)
        return (x - uz * side * off, z + ux * side * off)

    def dist(self, x, z):
        return min(seg_dist(x, z, a, b) for a, b in zip(self.points, self.points[1:]))

    def piece(self, i):
        """(d0, len, turn) of piece i, counted from 1 as in the spec's tables."""
        return (sum(p[0] for p in self.pieces[: i - 1]), *self.pieces[i - 1])

    def run(self, i, frac, off):
        """A straight run beside bend i, `off` studs out from the centre line on the outside of the
        turn: its middle and the `rot` (degrees) that lays a fence's length along the road."""
        d0, length, turn = self.piece(i)
        d = d0 + length * frac
        side = -1 if turn > 0 else 1
        _, (ux, uz) = self.pose(d)
        x, z = self.beside(d, side, off)
        return (x, z), math.degrees(math.atan2(-uz, ux)) % 360


def along(x, z, rot, k):
    """`k` studs along a fence laid at `rot` (its local X)."""
    return (x + math.cos(math.radians(rot)) * k, z - math.sin(math.radians(rot)) * k)


def seg_dist(x, z, a, b):
    dx, dz = b[0] - a[0], b[1] - a[1]
    ll = dx * dx + dz * dz
    t = max(0.0, min(1.0, ((x - a[0]) * dx + (z - a[1]) * dz) / ll)) if ll else 0.0
    return math.hypot(x - a[0] - dx * t, z - a[1] - dz * t)


# ── Shapes ─────────────────────────────────────────────────────────────────
def rect(min_x, max_x, min_z, max_z):
    return ("rect", min_x, max_x, min_z, max_z)


def disc(x, z, r):
    return ("disc", x, z, r)


def inside(x, z, sh, m=0.0):
    """In the shape, grown by m (negative m: at least -m inside it)."""
    if sh[0] == "rect":
        return sh[1] - m <= x <= sh[2] + m and sh[3] - m <= z <= sh[4] + m
    return math.hypot(x - sh[1], z - sh[2]) <= sh[3] + m


# ── Placement and D3 (ports of shared/Placement.luau and Dev/M6Maps.luau) ──
def legal(m, x, z, blockers):
    b = m["bounds"]
    if not (b[0] <= x <= b[1] and b[2] <= z <= b[3]):
        return False
    if m.get("allow") and not any(inside(x, z, s) for s in m["allow"]):
        return False
    if any(inside(x, z, s) for s in m.get("deny", [])):
        return False
    if any(lane.dist(x, z) < LANE_CLEAR for lane in m["lanes"]):
        return False
    if any(math.hypot(x - cx, z - cz) < r for cx, cz, r in m["noBuild"]):
        return False
    if any(math.hypot(x - cx, z - cz) < r + 1 for cx, cz, r in blockers):
        return False
    return not any(math.hypot(x - g["pos"][0], z - g["pos"][1]) < GATE_CLEAR for g in m["gates"])


def grid(m, blockers):
    b = m["bounds"]
    out = []
    x = math.ceil(b[0] / 3) * 3
    while x <= b[1]:
        z = math.ceil(b[2] / 3) * 3
        while z <= b[3]:
            if legal(m, x, z, blockers):
                out.append((x, z))
            z += 3
        x += 3
    return out


def stretch(lane, d0, d1):
    out, d = [], d0
    while d <= d1 + 1e-9:
        out.append(lane.at(d))
        d += 1
    return out


def queue(m, gate):
    lane = next((l for l in m["lanes"] if l.id == gate.get("lane")), m["lanes"][0])
    dist, row, rows = QUEUE
    return stretch(lane, gate["d"] - dist - row * (rows - 1), gate["d"] - dist)


def near(p, pts, r):
    return any(math.dist(p, q) <= r for q in pts)


# ── Dressing list ──────────────────────────────────────────────────────────
class Dressing:
    def __init__(self, rng):
        self.rng = rng
        self.items = []
        self.blockers = []

    def add(self, kind, x, z, block=0.0, rot=None, **kw):
        it = {"kind": kind, "x": round(x, 2), "z": round(z, 2)}
        it["rot"] = round(self.rng.uniform(0, 360) if rot is None else rot, 2)
        it.update(kw)
        if block > 0:
            it["block"] = round(block, 2)
            self.blockers.append((it["x"], it["z"], it["block"]))
        self.items.append(it)
        return it

    def block(self, x, z, r):
        """A blocker with no item of its own (torii and portal pillars)."""
        self.blockers.append((round(x, 2), round(z, 2), round(r, 2)))

    def apart(self, x, z, gap, kinds):
        return all(math.hypot(x - i["x"], z - i["z"]) > gap for i in self.items if i["kind"] in kinds)


def _lua(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, str):
        return f'"{v}"'
    return str(v)


def write(map_id, header, dressing):
    out = [*header, "local M = {}", "", "M.items = {"]
    for it in dressing.items:
        out.append("\t{ " + ", ".join(f"{k} = {_lua(v)}" for k, v in it.items()) + " },")
    out += ["}", "", "-- { x, z, radius }: Placement refuses a spot within radius + 1.", "M.blockers = {"]
    out += [f"\t{{ {b[0]}, {b[1]}, {b[2]} }}," for b in dressing.blockers]
    out += ["}", "", "return M"]
    dst = os.path.join(ROOT, "src", "shared", "mapart", f"{map_id}.luau")
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    with open(dst, "w", encoding="utf-8", newline="\n") as fh:
        fh.write("\n".join(out) + "\n")
    print(f"{len(dressing.items)} items, {len(dressing.blockers)} blockers -> {os.path.relpath(dst, ROOT)}")


# ── Preview ────────────────────────────────────────────────────────────────
def preview(path, m, dressing, colors):
    from PIL import Image, ImageDraw

    S, pad = 7, 10
    b = m["bounds"]
    w, h = int((b[1] - b[0] + 2 * pad) * S), int((b[3] - b[2] + 2 * pad) * S)
    img = Image.new("RGB", (w, h), colors["base"])
    d = ImageDraw.Draw(img)

    def P(x, z):
        return ((x - b[0] + pad) * S, (z - b[2] + pad) * S)

    def shape(sh, fill):
        if sh[0] == "rect":
            d.rectangle([P(sh[1], sh[3]), P(sh[2], sh[4])], fill=fill)
        else:
            d.ellipse([P(sh[1] - sh[3], sh[2] - sh[3]), P(sh[1] + sh[3], sh[2] + sh[3])], fill=fill)

    def circle(x, z, r, fill=None, outline=None):
        d.ellipse([P(x - r, z - r), P(x + r, z + r)], fill=fill, outline=outline)

    for sh in m.get("allow", []):
        shape(sh, colors["land"])
    for sh in m.get("deny", []):
        shape(sh, colors["deny"])
    d.rectangle([P(b[0], b[2]), P(b[1], b[3])], outline=(255, 255, 255))
    for lane in m["lanes"]:
        d.line([P(*p) for p in lane.points], fill=colors["road"], width=LANE_WIDTH * S, joint="curve")
    for x, z in grid(m, dressing.blockers):
        circle(x, z, 0.25, fill=(255, 255, 255))
    for x, z, r in m["noBuild"]:
        circle(x, z, r, outline=(255, 80, 80))
    for g in m["gates"]:
        circle(*g["pos"], GATE_CLEAR, outline=(255, 220, 0))
    for it in dressing.items:
        k, x, z = it["kind"], it["x"], it["z"]
        if k == "fence":
            d.line([P(*along(x, z, it["rot"], -it["scale"] / 2)), P(*along(x, z, it["rot"], it["scale"] / 2))], fill=colors["fence"], width=S)
            continue
        if k == "tree":
            circle(x, z, {"A": 2.5, "B": 2.0, "C": 1.5}.get(it["variant"], 6.0), fill=colors["tree"])
            continue
        r = {"lobe": it.get("scale", 4) / 2, "rim": it.get("scale", 2) / 2, "boulder": it.get("scale", 3) / 2, "pebble": it.get("scale", 1) / 2, "tuft": 1.0, "patch": it.get("scale", 4) / 2,
             "lily": it.get("scale", 2) / 2, "column": 1.4, "vent": 1.3, "scorch": it.get("scale", 6) / 2}.get(k, 1.0)
        if k == "dock":
            a = math.radians(it["rot"])
            ux, uz = math.cos(a), math.sin(a)
            d.line([P(x, z), P(x + ux * it["len"], z + uz * it["len"])], fill=colors["dock"], width=4 * S)
        elif k == "glint":
            d.line([P(x - 3, z), P(x + 3, z)], fill=colors["glint"], width=S // 2)
        elif k in ("patch", "scorch"):
            circle(x, z, r, outline=colors[k])
        else:
            circle(x, z, r, fill=colors[k])
    for x, z, r in dressing.blockers:
        circle(x, z, r, outline=(0, 0, 0))
    img.save(path)
