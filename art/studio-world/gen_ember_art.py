"""Ember Pass dressing (world-pass-spec 6.1 C2, m6-spec 5.3), seeded with random.Random(9) and
written as literals to src/shared/mapart/ember_pass.luau so positions never shift. Rerun after
changing the rules:

    python art/studio-world/gen_ember_art.py [preview.png]

Kinds: tree (`variant` of shared/Trees: maple A, snag B, sapling C, ember_pine, dead_tree), fence
(spike barricade on the outside of a bend), scorch (dark ground patch), boulder and pebble
(basalt), column (basalt column), vent (ember vent near a rift). `block` > 0 marks a blocker.
Nothing stands on the Anvil but 2 pebbles.
"""
import math
import random
import sys

import worldart as W

# world-pass-spec 2.7, Map 3: two branches that join on the tail.
TAIL = [(19, 0), (5, 17), (28, -127), (24, 110), (9, 0)]
BRANCH = [(6, 0), (20, 90), (20, -90), (13, 0), (28, -120), (28, 120)]
WEST = W.Lane("west", (-22.08, -92.86), 90, BRANCH + TAIL)
EAST = W.Lane("east", (7.20, -92.86), 90, [(n, -t) for n, t in BRANCH] + TAIL)
RIFTS = [(-22.08, -92.86), (7.20, -92.86)]
LAVA = [W.rect(-11.44, -3.44, -100, -58), W.disc(-7.44, -58, 6), W.disc(-22.5, -22.5, 6), W.disc(7.6, -22.5, 6)]
MAP = {
    "bounds": (-70, 60, -100, 55),
    "lanes": [WEST, EAST],
    "deny": LAVA,
    "noBuild": [(25, 39, 9), (-22.08, -94.86, 6), (7.20, -94.86, 6)],
    "gates": [
        {"d": 55, "lane": "west", "pos": (-47.54, -52.40)},
        {"d": 55, "lane": "east", "pos": (32.66, -52.40)},
        {"d": 130, "pos": (-7.44, -10.24)},
    ],
}
SHRINE = (25, 35)
SPAWN = (0, 26)
TORII_BACK = 6  # studs before the shrine along the tail (d 194)
ANVIL = W.rect(-21, 6, -54, -42)
KEEP_OUT = [(25, 47, 17), (SPAWN[0], SPAWN[1], 8), (25, 29, 9), (-22.08, -94.86, 9), (7.20, -94.86, 9)]
# Barricades: (lane, road piece). Six on the branch bends, two on the tail.
BARRICADES = [(WEST, 2), (WEST, 3), (WEST, 5), (EAST, 2), (EAST, 3), (EAST, 5), (WEST, 9), (WEST, 10)]
# 4 maples, 3 charred snags, 3 saplings (world-pass 4.4).
TREES = ["A", "A", "A", "A", "B", "B", "B", "C", "C", "C"]
TREE_BLOCK = {"A": 1.8, "B": 1.5, "C": 1.2}
STARTERS = [("west", 44, -1, 8), ("east", 44, 1, 8), ("west", 100, -1, 8), ("east", 100, 1, 8),
            ("west", 119, 1, 9), ("west", 150, -1, 8)]  # world-pass 2.10: lane, d, side, off


def road_dist(x, z):
    return min(WEST.dist(x, z), EAST.dist(x, z))


def lava_free(x, z, m):
    return not any(W.inside(x, z, s, m) for s in LAVA)


def clear(x, z, r):
    if any(math.hypot(x - kx, z - kz) < kr + r for kx, kz, kr in KEEP_OUT):
        return False
    return all(math.hypot(x - g["pos"][0], z - g["pos"][1]) >= 11 + r for g in MAP["gates"])


def main():
    rng = random.Random(9)
    d = W.Dressing(rng)
    queues = [p for g in MAP["gates"] for p in W.queue(MAP, g)]
    b = MAP["bounds"]

    def anywhere(m=3):
        return rng.uniform(b[0] + m, b[1] - m), rng.uniform(b[2] + m, b[3] - m)

    def open_ground(x, z, r):
        """Off the road, the lava, the keep-outs and the Anvil."""
        return (road_dist(x, z) > 5 + r and lava_free(x, z, r + 1.5) and clear(x, z, r)
                and not W.inside(x, z, ANVIL, r + 1) and b[0] + r < x < b[1] - r and b[2] + r < z < b[3] - r)

    def free(x, z, r, gap):
        return all(math.hypot(x - bx, z - bz) > br + r + gap for bx, bz, br in d.blockers)

    # Torii pillars (6.5 to each side) block placement.
    (tx, tz), (ux, uz) = WEST.pose(WEST.total - TORII_BACK)
    for side in (-6.5, 6.5):
        d.block(tx - uz * side, tz + ux * side, 0.8)
    # The Last Gate's two braziers (MapArt/Ember.afterGates), 7.5 to each side of the lane.
    (gx, gz), (ux, uz) = WEST.pose(130)
    for side in (-7.5, 7.5):
        d.block(gx - uz * side, gz + ux * side, 0.8)

    # Landmarks: two ember pines 12 studs off the lane at the Last Gate, and the great dead tree
    # between the rifts, clear of the lava run.
    for side in (-12, 12):
        x, z = WEST.beside(138, 1 if side > 0 else -1, abs(side))  # 8 past the line, clear of the queue
        assert lava_free(x, z, 3) and road_dist(x, z) >= 10, ("pine", x, z, road_dist(x, z))
        d.add("tree", x, z, block=3.0, variant="ember_pine", scale=1)
    spots = [(x / 2, z / 2) for x in range(-44, 15) for z in range(-190, -130)]
    spots = [(x, z) for x, z in spots if lava_free(x, z, 3) and road_dist(x, z) >= 10.5
             and all(math.hypot(x - rx, z - rz) >= 8 for rx, rz in RIFTS)]
    x, z = min(spots, key=lambda p: math.hypot(p[0] - (-7.44), p[1] - (-82)))
    d.add("tree", x, z, block=2.5, variant="dead_tree", scale=1.5)  # the map's landmark: seen over the lava

    # Spike barricades: 8 runs on the outside of bends, each blocked by three circles.
    for lane, piece in BARRICADES:
        for off in (7.0, 7.5, 8.0):
            for frac in (0.5, 0.4, 0.6, 0.3, 0.7):
                (x, z), rot = lane.run(piece, frac, off)
                posts = [W.along(x, z, rot, k) for k in (-3, 0, 3)]
                if (all(road_dist(px, pz) >= 6 and lava_free(px, pz, 2) and not W.inside(px, pz, ANVIL, 1.5)
                        and free(px, pz, 1.2, 0.5) for px, pz in posts) and clear(x, z, 0)):
                    break
            else:
                continue
            break
        else:
            raise SystemExit(f"no room for a barricade on {lane.id} piece {piece}")
        d.add("fence", x, z, rot=rot, style="spike", scale=8)
        for px, pz in posts:
            d.block(px, pz, 1.2)

    # Maples, snags and saplings: off the road, the lava, the queues and the Anvil, well apart.
    for i, variant in enumerate(TREES):
        west_half = i % 2 == 0
        for _ in range(20000):
            x, z = anywhere(4)
            if ((x < -7.44) == west_half and open_ground(x, z, 2.5) and road_dist(x, z) >= 8.5
                    and not W.near((x, z), queues, 19) and free(x, z, 2.5, 3) and d.apart(x, z, 13, ("tree",))):
                d.add("tree", x, z, block=TREE_BLOCK[variant], variant=variant, scale=round(rng.uniform(0.92, 1.1), 2))
                break
        else:
            raise SystemExit(f"no room for a {variant} tree")

    # Basalt columns: 5 near the rifts.
    placed = 0
    while placed < 5:
        rx, rz = RIFTS[placed % 2]
        a = rng.uniform(0, 2 * math.pi)
        dist = rng.uniform(11, 24)
        x, z = rx + math.cos(a) * dist, rz + math.sin(a) * dist
        if z < -70 and open_ground(x, z, 1.8) and free(x, z, 1.8, 3):
            d.add("column", x, z, block=1.6, scale=round(rng.uniform(5, 9), 2))
            placed += 1

    # Ember vents: 5 near the rifts.
    placed = 0
    while placed < 5:
        rx, rz = RIFTS[(placed + 1) % 2]
        a = rng.uniform(0, 2 * math.pi)
        dist = rng.uniform(9, 20)
        x, z = rx + math.cos(a) * dist, rz + math.sin(a) * dist
        if open_ground(x, z, 1.3) and free(x, z, 1.3, 2) and d.apart(x, z, 7, ("vent",)):
            d.add("vent", x, z, block=1.2)
            placed += 1

    # Basalt boulders: 18, away from the gate queues.
    placed, tries = 0, 0
    while placed < 18 and tries < 20000:
        tries += 1
        x, z = anywhere()
        s = rng.uniform(3.5, 8)
        if (open_ground(x, z, s / 2) and road_dist(x, z) > 5 + s / 2 and not W.near((x, z), queues, 18 + s / 2)
                and free(x, z, s / 2, 5)):
            d.add("boulder", x, z, block=s * 0.55, scale=round(s, 2), tone=1 if rng.random() < 0.6 else 2)
            placed += 1

    # Pebbles: 30. Two of them, the only dressing on the Anvil, then 28 elsewhere.
    placed = 0
    while placed < 2:
        x, z = rng.uniform(ANVIL[1] + 1, ANVIL[2] - 1), rng.uniform(ANVIL[3] + 1, ANVIL[4] - 1)
        if road_dist(x, z) > 4.5 and lava_free(x, z, 1) and d.apart(x, z, 6, ("pebble",)):
            d.add("pebble", x, z, scale=round(rng.uniform(0.6, 1.0), 2))
            placed += 1
    placed = 0
    while placed < 28:
        x, z = anywhere(2)
        if (road_dist(x, z) > 4.5 and lava_free(x, z, 1) and clear(x, z, 0) and not W.inside(x, z, ANVIL, 1)
                and free(x, z, 0, 0.5) and d.apart(x, z, 4, ("pebble",))):
            d.add("pebble", x, z, scale=round(rng.uniform(0.6, 1.6), 2))
            placed += 1

    # Scorch patches: 8 darker discs.
    placed = 0
    while placed < 8:
        size = rng.uniform(9, 18)
        x, z = anywhere(size / 2)
        if road_dist(x, z) > 3.5 + size / 2 and lava_free(x, z, size / 2) and d.apart(x, z, 20, ("scorch",)):
            d.add("scorch", x, z, scale=round(size, 2))
            placed += 1

    W.write("ember_pass", [
        "-- Ember Pass dressing (world-pass-spec 6.1 C2), generated by art/studio-world/gen_ember_art.py",
        "-- (random.Random(9)) and stored as literals so positions never shift. Do not edit by hand.",
        "-- kind: tree | fence | scorch | boulder | pebble | column | vent. `block`: blocker radius (studs).",
    ], d)
    report(d)
    if len(sys.argv) > 1:
        W.preview(sys.argv[1], MAP, d, {
            "base": (196, 176, 150), "land": (196, 176, 150), "deny": (255, 130, 40), "road": (92, 86, 96),
            "boulder": (72, 68, 84), "pebble": (110, 100, 120), "column": (40, 36, 52), "vent": (255, 170, 70),
            "scorch": (150, 132, 118), "tree": (200, 90, 50), "fence": (120, 80, 40),
        })


def report(d):
    """D3 counts with and without the blockers, starter spots, and gate positions on the road."""
    for g in MAP["gates"]:
        lane = EAST if g.get("lane") == "east" else WEST
        (x, z), _ = lane.pose(g["d"])
        print(f"gate d {g['d']} {g.get('lane', 'both')}: road ({x:.2f}, {z:.2f}) data {g['pos']}")
    west, east = W.stretch(WEST, 0, 115), W.stretch(EAST, 0, 115)
    queues = [W.queue(MAP, g) for g in MAP["gates"]]
    for label, blockers in (("bare", []), ("dressed", d.blockers)):
        spots = W.grid(MAP, blockers)
        print(f"D3 {label}: legal {len(spots)}, anvil {sum(W.inside(*p, ANVIL) for p in spots)}, "
              f"bothBranches16 {sum(W.near(p, west, 16) and W.near(p, east, 16) for p in spots)}, "
              f"west16 {sum(W.near(p, queues[0], 16) for p in spots)}, "
              f"east16 {sum(W.near(p, queues[1], 16) for p in spots)}, "
              f"last16 {sum(W.near(p, queues[2], 16) for p in spots)}")
    for lane_id, at, side, off in STARTERS:
        x, z = (WEST if lane_id == "west" else EAST).beside(at, side, off)
        print(f"starter {lane_id} d {at} side {side} off {off}: {'ok' if W.legal(MAP, x, z, d.blockers) else 'BLOCKED'}")


if __name__ == "__main__":
    main()
