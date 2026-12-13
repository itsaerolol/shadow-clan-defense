# Map completion: Crow Pine Pass, Bamboo Marsh, Ember Pass

2026-12-13. The owner: the three maps must be finished before any new or rethemed map.
Read against `design/world-pass-spec.md`, `design/m6-spec.md` 4.3 and 5.3, `design/art-direction.md` 2.4 to 2.6, and
the captures in `art/v1/captures/` (the `m2-*` set of 2026-12-13 and the `*-oni-eval-camera` shots).

**Fixed here** means written and built with `rojo build`, not yet seen in Studio. Rock and cliff shapes were checked
with a flat-shaded Python preview of the same maths, not with Roblox lighting or materials.

## All three maps

| What looked prototype | State |
|---|---|
| Cliffs read as a row of plain boxes: one face each, square to each other, about 4 parts per 40 studs where 2.4 asks 6 to 9 | **Fixed here.** Neighbours turn against each other; each has a sloped foot and a buttress |
| Rocks read as cubes with small bumps | **Fixed here.** A small tilted core, sloped wedges on three sides, a low peak |
| Yard had no border of flat stones (2.4) and no clan props (2.6: banner, weapon rack) | **Fixed here.** Stone border, two swaying banners, a spear rack |
| Rock and cliff faces are one flat colour. The Aether frames have a stone texture | Open, owner. Needs a `MaterialVariant` image: an upload or a free store texture (art-direction 7, item 5) |
| Ground is one flat tone with round patches | By spec (flat, "empty space is part of the look"). Change only if the owner asks |
| Beyond the cliff ring there is only sky | By spec (the ring fills the top of the frame). Check in the new captures |
| Clump trees read as stacked flat slabs, most on Ember Pass | Open, v1-world (`shared/Trees`, world-pass 4.2). The recipe matches the spec; the look is a judgement |

## Map 1, Crow Pine Pass

In place: the Crow's Knot and its landmark pine, two more landmark pines, ledges, fences, tufts, patches, chevrons,
torii, shrine, portal with shards, gates with every state, birds, falling leaves, swaying banners and strips.

Missing or weak after this pass: nothing further that a spec asks for.

## Map 2, Bamboo Marsh

In place: water, bed, banks, isles and mud rims, plank walkway with seams, posts and ropes, docks, gate wings,
lilies, glints, ripples, reeds, dragonflies, two marsh pines.

| What looked prototype | State |
|---|---|
| The map is not a bamboo marsh: the tallest stalk was 9.5 studs against 22 to 30 (m6 4.3), so no grove showed in the overview | **Fixed here.** Each clump is scaled up to 2.4 (about 23 studs) as far as it can be without hiding road or isle from the match camera. South clumps stay low |
| Isles and banks are flat rectangles with straight edges | Open, small. Rim rocks and reeds could break the lines; wait for the new captures |

## Map 3, Ember Pass

In place: ash ground and scorch, lava run and pools in basalt lips with lights and a slow glow, flagstone roads,
columns, vents with embers, spike barricades, two rifts, braziers, ash crows.

| What looked prototype | State |
|---|---|
| Lava read as dark cobble from the match camera | **Fixed here.** Short Neon streaks that breathe with the lava (art-direction 2.5) |
| The great dead tree, the map's landmark, read as a stick | **Fixed here.** 1.5 times the size |
| Maples are flat red and gold slabs | Open, v1-world, as above |

## Budgets (estimates, to be measured)

| | Before | Added | Limit |
|---|---|---|---|
| Art parts a map | about 1,300 to 1,350 with gates (`m6art`) | about 100 to 125 (cliffs 62, rocks 10 to 18, yard 25, lava 15) | 1,800 |
| Draw calls, 120 ninjas at Full detail | 889 | expected 0 to 3: same shapes and materials, Neon blocks already exist | 900 |
| Triangles, same scene | 466k | about 7k at most (parts out of view cost nothing) | 500k |
| Triangles, WO2 (60 oni) | 488k | the same parts, so 12k of headroom | 500k |
| WM1 motion time, map 1 | 0.33 ms mean, 0.74 p95 | 4 banner cloths a map; about 15 lava streaks on map 3 | 0.5 and 1.0 |

Draw calls have 11 to spare. Measure `farPerf` on map 1 and `m6art` on all three before this is called done.

## To check in Studio

1. `m6art` (parts under 1,800, shadow casters under 400, lights 8 to 10) and `wt1data,wt1map` on all three maps.
2. `farfill`, then `farPerf` on map 1, both detail settings. Over 900 or 500k: say so, the cliff feet go first.
   Also WO2 (triangles) and WM1 (motion time) on map 1, and WM1 on map 3.
3. Captures per map: match camera at shrine, mid-road and portal; one high overview; each gate; one low view outward.
4. Look for: gaps between turned cliff blocks that show sky; a cliff foot inside the build bounds; bamboo hiding the
   road or an isle; the hero catching on rock skirts; lava streaks floating above their pools.
