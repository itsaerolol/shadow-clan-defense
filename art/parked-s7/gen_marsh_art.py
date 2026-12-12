"""Bamboo Marsh dressing (m6-spec 4.3), seeded with random.Random(6) and written as literals to
src/shared/mapart/bamboo_marsh.luau so positions never shift. Rerun after changing the rules:

    python art/studio-world/gen_marsh_art.py

Kinds: grove (8 stalks), boulder (teal-grey), pebble, tuft (reeds, 2x height), patch (pale reed),
lily (pad, `flower`), fence (bamboo run). `block` > 0 marks a blocker (Placement keeps block + 1
studs away). Only things on land block, and nothing on the two isles or the reed bars blocks:
the isles are the map's best ground (4.2).
"""
import math
import os
import random

LANE = [(-45, -88), (-45, -60), (25, -60), (25, -32), (-30, -32), (-30, 4), (15, 4), (15, 26)]
BOUNDS = (-70, 55, -104, 46)
RECTS = {
    "north": (-70, 55, -104, -67),
    "twin": (-32, 14, -53, -39),
    "heron": (-22, 18, -25, -3),
    "south": (-70, 55, 11, 46),
}
DISCS = [(38, -46, 8), (-43, -14, 8)]
GATES = [(0, -60), (-12, -32)]
QUEUES = [(-6, -60), (-6, -32)]  # middle of each gate's queue
PADS = [(0, -70), (12, -70), (-12, -22), (0, -22)]
KEEP_OUT = [  # (x, z, r): shrine yard, spawn, portal, torii
    (15, 38, 17), (-10, 24, 8), (-45, -88, 10), (15, 15, 9),
]


def lane_dist(x, z):
    best = 1e9
    for (ax, az), (bx, bz) in zip(LANE, LANE[1:]):
        dx, dz = bx - ax, bz - az
        t = max(0.0, min(1.0, ((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz)))
        px, pz = ax + dx * t, az + dz * t
        best = min(best, math.hypot(x - px, z - pz))
    return best


def in_rect(x, z, r, m=0.0):
    return r[0] + m <= x <= r[1] - m and r[2] + m <= z <= r[3] - m


def on_land(x, z, m=0.0):
    if any(in_rect(x, z, r, m) for r in RECTS.values()):
        return True
    return any(math.hypot(x - dx, z - dz) <= dr - m for dx, dz, dr in DISCS)


def on_isle_or_bar(x, z, m=0.0):
    if in_rect(x, z, RECTS["twin"], -m) or in_rect(x, z, RECTS["heron"], -m):
        return True
    return any(math.hypot(x - dx, z - dz) <= dr + m for dx, dz, dr in DISCS)


def in_water(x, z, m=0.0):
    b = BOUNDS
    return b[0] + 3 <= x <= b[1] - 3 and b[2] + 3 <= z <= b[3] - 3 and not on_land(x, z, -m)


def clear(x, z, r):
    for kx, kz, kr in KEEP_OUT:
        if math.hypot(x - kx, z - kz) < kr + r:
            return False
    for px, pz in PADS:
        if math.hypot(x - px, z - pz) < 7 + r:
            return False
    for gx, gz in GATES:
        if math.hypot(x - gx, z - gz) < 12 + r:
            return False
    return True


def near_queue(x, z, r):
    # Keep blockers off the ground that reaches a gate queue (the reed16 / mist16 zones).
    return any(math.hypot(x - qx, z - qz) < 22 + r for qx, qz in QUEUES)


def edge_point(rng, inside=False):
    """A point on a water edge of a bank or isle: (x, z). `inside`: 0.8 to 3 studs onto the land."""
    while True:
        if inside:
            k = rng.choice(["north", "south", "twin", "heron"])
            r = RECTS[k]
            dep = rng.uniform(0.8, 3)
            if k == "north":
                x, z = rng.uniform(r[0] + 4, r[1] - 4), r[3] - dep
            elif k == "south":
                x, z = rng.uniform(r[0] + 4, r[1] - 4), r[2] + dep
            else:
                side = rng.randrange(4)
                if side < 2:
                    x, z = rng.uniform(r[0] + 2, r[1] - 2), (r[2] + dep) if side == 0 else (r[3] - dep)
                else:
                    z, x = rng.uniform(r[2] + 2, r[3] - 2), (r[0] + dep) if side == 2 else (r[1] - dep)
            if lane_dist(x, z) > 6 and clear(x, z, 0):
                return x, z
            continue
        k = rng.choice(["north", "south", "twin", "twin", "heron", "heron"])
        r = RECTS[k]
        if k == "north":
            x, z = rng.uniform(r[0] + 4, r[1] - 4), r[3] + rng.uniform(-0.5, 1.5)
        elif k == "south":
            x, z = rng.uniform(r[0] + 4, r[1] - 4), r[2] - rng.uniform(-0.5, 1.5)
        else:
            side = rng.randrange(4)
            if side < 2:
                x = rng.uniform(r[0] + 2, r[1] - 2)
                z = (r[2] - rng.uniform(0, 1.2)) if side == 0 else (r[3] + rng.uniform(0, 1.2))
            else:
                z = rng.uniform(r[2] + 2, r[3] - 2)
                x = (r[0] - rng.uniform(0, 1.2)) if side == 2 else (r[1] + rng.uniform(0, 1.2))
        if lane_dist(x, z) > 6 and clear(x, z, 0):
            return x, z


def main():
    rng = random.Random(6)
    items, blockers = [], []

    def add(kind, x, z, block=0.0, **kw):
        it = {"kind": kind, "x": round(x, 2), "z": round(z, 2), "rot": round(rng.uniform(0, 360), 2)}
        it.update(kw)
        if block > 0:
            it["block"] = round(block, 2)
            blockers.append((it["x"], it["z"], it["block"]))
        items.append(it)
        return it

    # Groves: 6 on bank corners (they block), 6 on mud mounds in the water (dressing only).
    corners = [(-62, -97), (47, -97), (-63, -75), (47, -76), (-62, 38), (47, 17)]
    for cx, cz in corners:
        x, z = cx + rng.uniform(-2, 2), cz + rng.uniform(-2, 2)
        add("grove", x, z, block=3.5, stalks=8)
    placed = 0
    while placed < 6:
        x, z = rng.uniform(-66, 51), rng.uniform(-64, 8)
        if in_water(x, z, 5) and lane_dist(x, z) > 11 and not on_isle_or_bar(x, z, 5) and clear(x, z, 4):
            if all(math.hypot(x - i["x"], z - i["z"]) > 14 for i in items if i["kind"] == "grove"):
                add("grove", x, z, stalks=8, mound=True)
                placed += 1

    # Fences: three bamboo runs along the outside of each 180 degree turn (8 studs each).
    for z0 in (-60, -50, -40):
        add("fence", 29.6, z0 + 4, style="bamboo", scale=8)
        items[-1]["rot"] = 90
    for z0 in (-28, -18, -8):
        add("fence", -34.6, z0 + 4, style="bamboo", scale=8)
        items[-1]["rot"] = 90
    # Fence posts stand in the water: nothing to block.

    # Boulders: 6 on land (bank ground away from the gate zones), 4 in the water as stepping stones.
    placed = 0
    while placed < 6:
        x, z = rng.uniform(-66, 51), rng.choice([rng.uniform(-100, -71), rng.uniform(15, 43)])
        s = rng.uniform(4.5, 8)
        if on_land(x, z, 3) and not on_isle_or_bar(x, z, 3) and lane_dist(x, z) > 7 + s / 2 and clear(x, z, s / 2) and not near_queue(x, z, s / 2):
            if all(math.hypot(x - b[0], z - b[1]) > b[2] + s / 2 + 6 for b in blockers):
                add("boulder", x, z, block=s * 0.55, scale=round(s, 2), tone=1 if rng.random() < 0.6 else 2)
                placed += 1
    placed = 0
    while placed < 4:
        x, z = rng.uniform(-60, 45), rng.uniform(-62, 6)
        if in_water(x, z, 3) and lane_dist(x, z) > 7 and not on_isle_or_bar(x, z, 3) and clear(x, z, 2):
            add("boulder", x, z, scale=round(rng.uniform(2.4, 3.4), 2), tone=2, water=True)
            placed += 1

    # Pebbles: 20 on land, near edges and rocks; small, no block.
    placed = 0
    while placed < 20:
        x, z = edge_point(rng, inside=True)
        add("pebble", x, z, scale=round(rng.uniform(0.6, 1.4), 2))
        placed += 1

    # Reeds: 30 tufts along the water edges, 2x height.
    for _ in range(30):
        x, z = edge_point(rng)
        add("tuft", x, z, scale=2)

    # Pale reed patches on the banks and isles: 8.
    patches = [("north", 4), ("south", 2), ("twin", 1), ("heron", 1)]
    for k, n in patches:
        r = RECTS[k]
        for _ in range(n):
            while True:
                x, z = rng.uniform(r[0] + 3, r[1] - 3), rng.uniform(r[2] + 3, r[3] - 3)
                if lane_dist(x, z) > 6 and clear(x, z, 0):
                    break
            add("patch", x, z, scale=round(rng.uniform(5, 9), 2))

    # Lily pads: 20 on the water, 4 with a flower.
    placed = 0
    while placed < 20:
        x, z = rng.uniform(-64, 50), rng.uniform(-64, 8)
        if in_water(x, z, 2) and lane_dist(x, z) > 6 and clear(x, z, 0):
            add("lily", x, z, scale=round(rng.uniform(1.5, 3), 2), flower=placed < 4)
            placed += 1

    out = [
        "-- Bamboo Marsh dressing (m6-spec 4.3), generated by art/studio-world/gen_marsh_art.py",
        "-- (random.Random(6)) and stored as literals so positions never shift. Do not edit by hand.",
        "-- kind: grove | boulder | pebble | tuft | patch | lily | fence. `block`: blocker radius (studs).",
        "local M = {}",
        "",
        "M.items = {",
    ]
    for it in items:
        parts = []
        for k, v in it.items():
            if isinstance(v, bool):
                v = "true" if v else "false"
            elif isinstance(v, str):
                v = f'"{v}"'
            parts.append(f"{k} = {v}")
        out.append("\t{ " + ", ".join(parts) + " },")
    out.append("}")
    out.append("")
    out.append("-- { x, z, radius }: Placement refuses a spot within radius + 1.")
    out.append("M.blockers = {")
    for b in blockers:
        out.append(f"\t{{ {b[0]}, {b[1]}, {b[2]} }},")
    out.append("}")
    out.append("")
    out.append("return M")
    here = os.path.dirname(os.path.abspath(__file__))
    dst = os.path.join(here, "..", "..", "src", "shared", "mapart", "bamboo_marsh.luau")
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    with open(dst, "w", encoding="utf-8", newline="\n") as fh:
        fh.write("\n".join(out) + "\n")
    print(f"{len(items)} items, {len(blockers)} blockers -> {os.path.normpath(dst)}")


if __name__ == "__main__":
    main()
