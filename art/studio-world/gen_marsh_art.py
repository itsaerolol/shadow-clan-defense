"""Bamboo Marsh dressing (world-pass-spec 6.1 C1, m6-spec 4.3), seeded with random.Random(6) and
written as literals to src/shared/mapart/bamboo_marsh.luau so positions never shift. Rerun after
changing the rules:

    python art/studio-world/gen_marsh_art.py [preview.png]

Kinds: tree (`variant` of shared/Trees: bamboo A, B, C or marsh_pine; `water` = on a mud mound),
fence (bamboo run), boulder (teal-grey; `water` = stepping stone), pebble, tuft (reed, 2x height),
patch (pale reed), lily (`flower`), dock (plank jetty, `len` studs along `rot`), glint, lobe (round
of land on a straight edge), rim (low rock at an edge).
`block` > 0 marks a blocker. Only things on land block, and nothing blocks on the two isles or the
reed bars: they are the map's best ground (m6-spec 4.2).
"""
import math
import random
import sys

import worldart as W

# world-pass-spec 2.7, Map 2.
MAIN = W.Lane("main", (-47.70, -85.16), 90, [
    (6, 0), (8, 25), (26, -115), (14, -12), (10, 12), (13, 0), (12, 0), (42, 180), (6, -8), (11, 16),
    (6, -8), (16, 0), (55, -180), (8, 35), (16, -70), (8, 35), (20, 90), (7, 0),
])
BANKS = {"north": W.rect(-70, 55, -104, -62.5), "south": W.rect(-70, 55, 11, 46)}
ISLES = {"twin": W.rect(-35, 11, -48.5, -35.5), "heron": W.rect(-30, 14, -21.75, -0.75)}
BARS = [W.disc(38, -42, 8), W.disc(-56, -11.25, 8)]
MAP = {
    "bounds": (-70, 55, -104, 46),
    "lanes": [MAIN],
    "allow": [*BANKS.values(), *ISLES.values(), *BARS],
    "noBuild": [(15, 30, 9), (-47.70, -87.16, 6)],
    "gates": [
        {"d": 73, "pos": (-4.85, -55.49)},
        {"d": 163, "pos": (-20.78, -28.75)},
    ],
}
SHRINE = (15, 26)
SPAWN = (-10, 24)
TORII_BACK = 5  # studs before the shrine along the lane
KEEP_OUT = [(15, 38, 17), (SPAWN[0], SPAWN[1], 8), (-47.70, -87.16, 10), (15, 21, 9)]  # yard, spawn, portal, torii
# Landmarks (world-pass 4.4): the north bank by the portal and the south bank east of the shrine,
# each leaning out over the water (`rot` 270 leans +Z, 90 leans -Z).
PINES = [(-22, -69, 270), (39, 30, 90)]  # clear of the portal road: at x -32 it hid the hero there
# Bamboo on the bank corners (x, z, variant) and then on mud mounds in the water (variants).
CORNERS = [(-62, -97, "A"), (47, -97, "A"), (-63, -73, "B"), (47, -75, "A"), (-62, 38, "A"), (48, 17, "B")]
MOUNDS = ["A", "B", "C", "B", "C", "B"]
CLUMP_BLOCK = {"A": 2.0, "B": 1.6, "C": 1.2}
# Fences: 3 runs along the outside of each hairpin (pieces 8 and 13 of the road).
FENCES = [(8, f) for f in (0.22, 0.5, 0.78)] + [(13, f) for f in (0.25, 0.5, 0.75)]
STARTERS = [(66, 1, 8), (60, -1, 10), (262, -1, 9), (240, 1, 9), (262, 1, 8)]  # world-pass 2.10: d, side, off


def on_land(x, z, m=0.0):
    return any(W.inside(x, z, s, m) for s in MAP["allow"])


def on_isle_or_bar(x, z, m=0.0):
    return any(W.inside(x, z, s, m) for s in [*ISLES.values(), *BARS])


def in_water(x, z, m=0.0):
    b = MAP["bounds"]
    return b[0] + 3 <= x <= b[1] - 3 and b[2] + 3 <= z <= b[3] - 3 and not on_land(x, z, m)


def clear(x, z, r):
    if any(math.hypot(x - kx, z - kz) < kr + r for kx, kz, kr in KEEP_OUT):
        return False
    return all(math.hypot(x - g["pos"][0], z - g["pos"][1]) >= 10 + r for g in MAP["gates"])


def edge_point(rng, inward=(-1.2, 0.8)):
    """A point beside a water edge: `inward` studs from the edge into the land (negative: water)."""
    shapes = [BANKS["north"], BANKS["south"], ISLES["twin"], ISLES["twin"], ISLES["heron"], ISLES["heron"], *BARS]
    while True:
        s = rng.choice(shapes)
        dep = rng.uniform(*inward)
        if s[0] == "disc":
            a = rng.uniform(0, 2 * math.pi)
            x, z = s[1] + math.cos(a) * (s[3] - dep), s[2] + math.sin(a) * (s[3] - dep)
        elif s == BANKS["north"]:
            x, z = rng.uniform(s[1] + 4, s[2] - 4), s[4] - dep
        elif s == BANKS["south"]:
            x, z = rng.uniform(s[1] + 4, s[2] - 4), s[3] + dep
        else:
            side = rng.randrange(4)
            if side < 2:
                x, z = rng.uniform(s[1] + 2, s[2] - 2), (s[3] + dep) if side == 0 else (s[4] - dep)
            else:
                z, x = rng.uniform(s[3] + 2, s[4] - 2), (s[1] + dep) if side == 2 else (s[2] - dep)
        if MAIN.dist(x, z) > 5 and clear(x, z, 0):
            return x, z


# m6-spec 4.3 asks bamboo 22 to 30 tall. The match camera looks from the south at about 40 degrees,
# so a clump hides what lies north of it for its height / 0.85 studs. Each one is scaled as tall as
# it can be without hiding the road or an isle. South of z 10 it stands by the camera: kept low.
def tall(x, z, most=2.4, least=1.0):
    s = 1.4 if z > 10 else most
    while s > least:
        reach = 9.5 * s / 0.85  # 9.5: the tallest stalk in shared/Trees
        hides = any(abs(x - px) < 5 and 0 < z - pz < reach for px, pz in MAIN.points) or any(
            on_isle_or_bar(x + dx, z - k) for k in range(1, int(reach) + 1) for dx in (-3, 0, 3))
        if not hides:
            break
        s -= 0.2
    return round(max(s, least), 2)


# The banks and isles are plain rectangles. Rounds of land and low rocks along their straight edges,
# and a rock on each isle corner, break the lines. Visual only, nothing blocks. Own seed, and added
# last, so the positions above never shift.
def shore(d, off_docks, off_fences):
    rng = random.Random(16)
    n, s = BANKS["north"], BANKS["south"]
    edges = [((n[1], n[4]), (n[2], n[4]), (0, 1)), ((s[1], s[3]), (s[2], s[3]), (0, -1))]
    corners = []
    for _, x0, x1, z0, z1 in ISLES.values():
        edges += [((x0, z0), (x1, z0), (0, -1)), ((x0, z1), (x1, z1), (0, 1)),
                  ((x0, z0), (x0, z1), (-1, 0)), ((x1, z0), (x1, z1), (1, 0))]
        corners += [(x0, z0, -1, -1), (x1, z0, 1, -1), (x0, z1, -1, 1), (x1, z1, 1, 1)]

    def free(x, z, r):
        return (MAIN.dist(x, z) > 4.5 + r and clear(x, z, 0) and off_docks(x, z, r) and off_fences(x, z, r)
                and d.apart(x, z, 2.5 + r, ("tree", "boulder", "lily")))

    for x, z, sx, sz in corners:
        x, z = x + sx * 0.5, z + sz * 0.5
        size = rng.uniform(2.6, 3.6)
        if free(x, z, size / 2):
            d.add("rim", x, z, rot=round(45 if sx == sz else 135, 2), scale=round(size, 2), tone=2)
    lobe = True
    for (ax, az), (bx, bz), (ox, oz) in edges:
        length = math.hypot(bx - ax, bz - az)
        ux, uz = (bx - ax) / length, (bz - az) / length
        t = rng.uniform(3, 6)
        while t < length - 3:
            size = rng.uniform(3.5, 6.5) if lobe else rng.uniform(1.8, 3.4)
            out = rng.uniform(-0.3, 0.3) if lobe else rng.uniform(0.8, 1.6)
            x, z = ax + ux * t + ox * out, az + uz * t + oz * out
            if free(x, z, size / 2):
                if lobe:
                    d.add("lobe", x, z, rot=0, scale=round(size, 2))
                else:
                    d.add("rim", x, z, rot=round((0 if ux else 90) + rng.uniform(-20, 20), 2), scale=round(size, 2),
                          tone=1 if rng.random() < 0.6 else 2)
            t += size / 2 + rng.uniform(2.5, 5.5)
            lobe = not lobe


def main():
    rng = random.Random(6)
    d = W.Dressing(rng)
    queues = [p for g in MAP["gates"] for p in W.queue(MAP, g)]

    # Docks: 3 jetties from the two banks. The whole deck is over water and off the road.
    LEN = 6.0
    placed = 0
    while placed < 3:
        bank = "north" if placed < 2 else "south"
        s = BANKS[bank]
        x = rng.uniform(s[1] + 6, s[2] - 6)
        z, rot = (s[4], 90) if bank == "north" else (s[3], 270)
        uz = 1 if rot == 90 else -1
        samples = [(x + dx, z + uz * k) for k in range(1, int(LEN) + 1) for dx in (-2, 2)]
        if all(not on_land(px, pz) and MAIN.dist(px, pz) > 6 for px, pz in samples) and clear(x, z + uz * 3, 3):
            if d.apart(x, z, 25, ("dock",)):
                d.add("dock", x, z, rot=rot, len=LEN)
                placed += 1

    def off_fences(x, z, m):
        return all(W.seg_dist(x, z, W.along(i["x"], i["z"], i["rot"], -4), W.along(i["x"], i["z"], i["rot"], 4)) > m
                   for i in d.items if i["kind"] == "fence")

    def off_docks(x, z, m):
        for i in d.items:
            if i["kind"] == "dock":
                a = math.radians(i["rot"])
                end = (i["x"] + math.cos(a) * i["len"], i["z"] + math.sin(a) * i["len"])
                if W.seg_dist(x, z, (i["x"], i["z"]), end) < 2 + m:
                    return False
        return True

    # Torii pillars (6.5 to each side) and portal pillars (7.8) block placement.
    (tx, tz), (ux, uz) = MAIN.pose(MAIN.total - TORII_BACK)
    for side in (-6.5, 6.5):
        d.block(tx - uz * side, tz + ux * side, 0.8)
    (px, pz), (ux, uz) = MAIN.pose(0)
    for side in (-7.8, 7.8):
        d.block(px - ux * 2 - uz * side, pz - uz * 2 + ux * side, 1.0)

    for x, z, rot in PINES:
        assert on_land(x, z, -1) and MAIN.dist(x, z) >= 10, ("pine", x, z, MAIN.dist(x, z))
        d.add("tree", x, z, block=3.0, rot=rot, variant="marsh_pine", scale=1)
    for x, z, variant in CORNERS:
        x, z = x + rng.uniform(-1.5, 1.5), z + rng.uniform(-1.5, 1.5)
        assert on_land(x, z) and MAIN.dist(x, z) >= 10, ("grove", x, z, MAIN.dist(x, z))
        d.add("tree", x, z, block=CLUMP_BLOCK[variant], variant=variant, scale=tall(x, z))
    for piece, frac in FENCES:
        (x, z), rot = MAIN.run(piece, frac, 5.8)
        d.add("fence", x, z, rot=rot, style="bamboo", scale=8)
    for variant in MOUNDS:
        for _ in range(5000):
            x, z = rng.uniform(-65, 50), rng.uniform(-62, 8)
            if (in_water(x, z, 3.5) and MAIN.dist(x, z) > 10 and not on_isle_or_bar(x, z, 5) and clear(x, z, 3)
                    and off_docks(x, z, 4) and off_fences(x, z, 4) and d.apart(x, z, 14, ("tree",))):
                by_portal = x < -40 and z < -30  # in front of the portal road from the match camera
                d.add("tree", x, z, variant=variant, scale=1 if by_portal else tall(x, z), water=True)
                break
        else:
            raise SystemExit(f"no room for a {variant} mound")

    # Boulders: 6 on bank ground away from the gate queues, 4 in the water as stepping stones.
    placed = 0
    while placed < 6:
        x = rng.uniform(-66, 51)
        z = rng.choice([rng.uniform(-100, -66), rng.uniform(15, 43)])
        s = rng.uniform(4.5, 8)
        if (on_land(x, z, -2) and not on_isle_or_bar(x, z, 3) and MAIN.dist(x, z) > 5 + s / 2 and clear(x, z, s / 2)
                and not W.near((x, z), queues, 20 + s / 2)
                and all(math.hypot(x - b[0], z - b[1]) > b[2] + s / 2 + 5 for b in d.blockers)):
            d.add("boulder", x, z, block=s * 0.55, scale=round(s, 2), tone=1 if rng.random() < 0.6 else 2)
            placed += 1
    placed = 0
    while placed < 4:
        x, z = rng.uniform(-64, 50), rng.uniform(-60, 8)
        if (in_water(x, z, 3) and MAIN.dist(x, z) > 7 and clear(x, z, 2) and off_docks(x, z, 2)
                and off_fences(x, z, 3) and d.apart(x, z, 12, ("boulder",)) and d.apart(x, z, 6, ("tree",))):
            d.add("boulder", x, z, scale=round(rng.uniform(2.4, 3.4), 2), tone=2, water=True)
            placed += 1

    # Pebbles: 20 on land near edges.
    placed = 0
    while placed < 20:
        x, z = edge_point(rng, inward=(0.8, 3))
        if on_land(x, z, -0.6) and off_docks(x, z, 1) and d.apart(x, z, 2.5, ("pebble", "boulder", "tree")):
            d.add("pebble", x, z, scale=round(rng.uniform(0.6, 1.4), 2))
            placed += 1

    # Reeds: 30 tufts along the water edges.
    placed = 0
    while placed < 30:
        x, z = edge_point(rng)
        if off_docks(x, z, 1.5) and off_fences(x, z, 1) and d.apart(x, z, 3, ("tuft", "tree")):
            d.add("tuft", x, z, scale=2)
            placed += 1

    # Pale reed patches: 8.
    for shape, n in ((BANKS["north"], 4), (BANKS["south"], 2), (ISLES["twin"], 1), (ISLES["heron"], 1)):
        placed = 0
        while placed < n:
            size = rng.uniform(5, 9)
            x, z = rng.uniform(shape[1] + size / 2, shape[2] - size / 2), rng.uniform(shape[3] + size / 2, shape[4] - size / 2)
            if MAIN.dist(x, z) > 3.5 + size / 2 and clear(x, z, 0) and d.apart(x, z, 8, ("patch",)):
                d.add("patch", x, z, scale=round(size, 2))
                placed += 1

    # Lily pads: 20 on the water, the first 4 with a flower.
    placed = 0
    while placed < 20:
        x, z = rng.uniform(-64, 50), rng.uniform(-66, 12)
        if (in_water(x, z, 1.8) and MAIN.dist(x, z) > 6 and clear(x, z, 0) and off_docks(x, z, 2)
                and off_fences(x, z, 1.5) and d.apart(x, z, 4, ("tree",)) and d.apart(x, z, 3.5, ("lily", "boulder", "tuft"))):
            d.add("lily", x, z, scale=round(rng.uniform(1.5, 3), 2), flower=placed < 4)
            placed += 1

    # Water glints: 12 pale strips. The motion runner fades and slides them.
    placed = 0
    while placed < 12:
        x, z = rng.uniform(-64, 49), rng.uniform(-62, 10)
        ends = [(x - 3, z), (x, z), (x + 3, z)]
        if (all(not on_land(px, pz, 0.8) and MAIN.dist(px, pz) > 5 and off_fences(px, pz, 0.8) for px, pz in ends)
                and off_docks(x, z, 3) and d.apart(x, z, 9, ("glint",)) and d.apart(x, z, 4, ("lily", "boulder", "tree"))):
            d.add("glint", x, z, rot=0)
            placed += 1

    shore(d, off_docks, off_fences)

    W.write("bamboo_marsh", [
        "-- Bamboo Marsh dressing (world-pass-spec 6.1 C1), generated by art/studio-world/gen_marsh_art.py",
        "-- (random.Random(6)) and stored as literals so positions never shift. Do not edit by hand.",
        "-- kind: tree | fence | boulder | pebble | tuft | patch | lily | dock | glint | lobe | rim.",
        "-- `block`: blocker radius (studs).",
    ], d)
    report(d)
    if len(sys.argv) > 1:
        W.preview(sys.argv[1], MAP, d, {
            "base": (50, 130, 150), "land": (86, 150, 78), "deny": (255, 130, 40), "road": (170, 128, 86),
            "boulder": (104, 140, 150), "pebble": (60, 90, 100), "tuft": (210, 240, 120), "patch": (150, 205, 130),
            "lobe": (110, 180, 90), "rim": (60, 90, 100), "lily": (20, 90, 40), "dock": (200, 160, 110), "glint": (200, 240, 245), "tree": (40, 110, 40), "fence": (230, 230, 120),
        })


def report(d):
    """D3 counts with and without the blockers, starter spots, and gate positions on the road."""
    for g in MAP["gates"]:
        (x, z), _ = MAIN.pose(g["d"])
        print(f"gate d {g['d']}: road ({x:.2f}, {z:.2f}) data {g['pos']}")
    reed, mist = (W.queue(MAP, g) for g in MAP["gates"])
    back = W.stretch(MAIN, 163, 284)
    for label, blockers in (("bare", []), ("dressed", d.blockers)):
        spots = W.grid(MAP, blockers)
        print(f"D3 {label}: legal {len(spots)}, reed16 {sum(W.near(p, reed, 16) for p in spots)}, "
              f"mist16 {sum(W.near(p, mist, 16) for p in spots)}, "
              f"both18 {sum(W.near(p, reed, 18) and W.near(p, mist, 18) for p in spots)}, "
              f"both16 {sum(W.near(p, reed, 16) and W.near(p, mist, 16) for p in spots)}, "
              f"back16 {sum(W.near(p, back, 16) for p in spots)}")
    for spot in STARTERS:
        x, z = MAIN.beside(*spot)
        print(f"starter d {spot[0]} side {spot[1]} off {spot[2]}: {'ok' if W.legal(MAP, x, z, d.blockers) else 'BLOCKED'}")
    print(f"spawn on ground: {on_land(*SPAWN)}")


if __name__ == "__main__":
    main()
