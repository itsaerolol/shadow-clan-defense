# Parked: M6 S7 Bamboo Marsh art (first pass, never run)

Held on 2026-12-12 by the owner's world-pass change (winding roads, animated world, new trees).
The art here assumes the m6-spec 4.2 straight legs and right-angle corners, so it is not wired in.

- `MapArtMarsh.luau`: the 4.3 recipe (water, banks, walkway on posts, groves, fences, rocks, reeds,
  lilies, cliffs, gate wings, pad docks). Was `src/server/Match/MapArtMarsh.luau`.
- `gen_marsh_art.py` + `bamboo_marsh.luau`: dressing generator (Random(6)) and its output. Was
  written to `src/shared/mapart/`. Placement reads `shared/mapart/<id>.blockers` when present.

Kept in `src` because they do not depend on road shape: `MapArt.kit` (recipes exported, cliffs,
shrine and portal take bounds, base and a reed ring), the `bamboo_marsh` LightingData row, lighting
by map id in `Map.build`, the graybox resetting the baseplate collision, and the `m6art` check.
Reuse what fits once docs/design/world-pass-spec.md lands.
